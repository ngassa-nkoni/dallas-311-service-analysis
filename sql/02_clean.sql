-- 02_clean.sql
-- Turns the raw text table into a typed, cleaned table: clean.service_requests
--
-- Main decisions (each one is explained in the README):
--   1. Dates are converted from text to real timestamps.
--   2. Department names that changed over the years are merged
--      (for example "Sanitation Services" -> "Sanitation").
--   3. The "promise" each resident is given (e.g. "4 Business Days") is turned
--      into an actual deadline timestamp. Business days skip weekends
--      (city holidays are not removed - noted as a limitation).
--   4. Data-quality problems are FLAGGED, not deleted, so they stay visible.
--   5. Fiscal year follows the City of Dallas: Oct 1 - Sep 30
--      (FY2025 = Oct 2024 - Sep 2025).

DROP SCHEMA IF EXISTS clean CASCADE;
CREATE SCHEMA clean;

-- Adds N business days (Mon-Fri) to a date.
-- Example: Friday + 1 business day = Monday.
CREATE FUNCTION clean.add_business_days(start_date date, n int)
RETURNS date
LANGUAGE sql IMMUTABLE AS $$
    SELECT CASE
        WHEN n IS NULL THEN NULL
        ELSE
            -- if the request came in on a weekend, count from the Friday before
            (start_date - GREATEST(EXTRACT(ISODOW FROM start_date)::int - 5, 0))
            + (n / 5) * 7
            + (n % 5)
            + CASE WHEN LEAST(EXTRACT(ISODOW FROM start_date)::int, 5) + (n % 5) > 5
                   THEN 2 ELSE 0 END
    END
$$;

CREATE TABLE clean.service_requests AS
WITH typed AS (
    SELECT
        unique_key,
        service_request_number,
        NULLIF(TRIM(address), '')                            AS address,
        -- a few requests list 2-3 districts ("13,9"): keep the first one, flag it
        NULLIF(SPLIT_PART(city_council_district, ',', 1), '')::int AS council_district,
        COALESCE(city_council_district LIKE '%,%', FALSE)    AS multi_district_flag,
        CASE TRIM(department)
            WHEN 'Sanitation Services'           THEN 'Sanitation'
            WHEN 'Water Utilities'               THEN 'Dallas Water Utilities'
            WHEN 'Dallas Police'                 THEN 'Police Department'
            WHEN 'Transportation'                THEN 'Transportation and Public Works Department'
            WHEN 'Convention & Event Services'   THEN 'Convention and Event Services'
            WHEN 'Park & Recreation'             THEN 'Parks Department'
            WHEN ''                              THEN 'Unknown'
            ELSE TRIM(department)
        END                                                  AS department,
        COALESCE(NULLIF(TRIM(service_request_type), ''), 'Unknown') AS request_type,
        -- the same request type was renamed when departments merged, e.g.
        -- "Parking - Report a Violation - TRN" -> "... - TPW". Strip the
        -- department code at the end so both versions group together.
        REGEXP_REPLACE(COALESCE(NULLIF(TRIM(service_request_type), ''), 'Unknown'),
                       '\s*-\s*[A-Z]{2,5}$', '')                AS request_category,
        -- city staff test records ("TEST CRM", "Test SR" ...)
        COALESCE(service_request_type ~* '^\s*(csr )?test', FALSE) AS is_test_record,
        NULLIF(TRIM(ert_estimated_response_time), '')        AS ert_text,
        NULLIF(overall_service_request_due_date, '')::timestamp AS city_due_ts,
        TRIM(status)                                         AS status,
        NULLIF(created_date, '')::timestamp                  AS created_ts,
        NULLIF(closed_date, '')::timestamp                   AS closed_ts,
        NULLIF(TRIM(REPLACE(outcome, CHR(160), ' ')), '')    AS outcome,
        COALESCE(NULLIF(TRIM(priority), ''), 'Unknown')      AS priority,
        COALESCE(NULLIF(TRIM(method_received_description), ''), 'Unknown') AS channel,
        -- "(32.788,-96.766)" -> latitude / longitude
        NULLIF(SPLIT_PART(TRIM(BOTH '()' FROM lat_location), ',', 1), '')::numeric(10,6) AS latitude,
        NULLIF(SPLIT_PART(TRIM(BOTH '()' FROM lat_location), ',', 2), '')::numeric(10,6) AS longitude
    FROM raw.service_requests
),
promise AS (
    SELECT
        t.*,
        -- "4 Business Days" -> 4 and 'Business Days'
        (REGEXP_MATCH(ert_text, '^(\d+) (Hours|Business Days|Calendar Days)$'))[1]::int AS ert_amount,
        (REGEXP_MATCH(ert_text, '^(\d+) (Hours|Business Days|Calendar Days)$'))[2]      AS ert_unit
    FROM typed t
)
SELECT
    p.*,
    -- deadline promised to the resident
    CASE p.ert_unit
        WHEN 'Hours'         THEN p.created_ts + p.ert_amount * INTERVAL '1 hour'
        WHEN 'Calendar Days' THEN (p.created_ts::date + p.ert_amount) + TIME '23:59:59'
        WHEN 'Business Days' THEN clean.add_business_days(p.created_ts::date, p.ert_amount) + TIME '23:59:59'
    END                                                                AS promise_due_ts,
    CASE p.ert_unit
        WHEN 'Hours'         THEN p.ert_amount / 24.0
        WHEN 'Calendar Days' THEN p.ert_amount
        WHEN 'Business Days' THEN p.ert_amount * 7 / 5.0
    END                                                                AS promise_days_approx,
    -- fiscal year: Oct-Dec belong to the NEXT fiscal year
    EXTRACT(YEAR FROM p.created_ts)::int
        + CASE WHEN EXTRACT(MONTH FROM p.created_ts) >= 10 THEN 1 ELSE 0 END AS fiscal_year,
    ROUND(EXTRACT(EPOCH FROM p.closed_ts - p.created_ts) / 86400.0, 3)     AS days_to_close,
    -- ---------- data-quality flags ----------
    (p.status LIKE '%Duplicate%')                                      AS is_duplicate,
    (p.status LIKE '%Transferred%' OR p.status = 'Canceled')           AS is_transferred_or_canceled,
    (p.status NOT LIKE 'Closed%' AND p.status <> 'Canceled')           AS is_open,
    (p.closed_ts = p.created_ts)                                       AS closed_at_intake_flag,
    (p.closed_ts < p.created_ts)                                       AS bad_close_date_flag,
    (p.ert_amount IS NULL)                                             AS missing_promise_flag,
    (p.ert_amount > 60)                                                AS unusual_promise_flag  -- e.g. "110 Business Days"
FROM promise p;

-- One more derived column: did the city keep its promise?
--   TRUE  = closed on or before the promised deadline
--   FALSE = closed late, OR still open and already past the deadline
--   NULL  = not measurable (test record, duplicate, transferred, no promise,
--           bad close date, or still open but not yet due)
-- Data was pulled on 2026-12-08, so that is "today" for open requests.
ALTER TABLE clean.service_requests ADD COLUMN met_promise boolean;
UPDATE clean.service_requests
SET met_promise = CASE
        WHEN is_test_record OR is_duplicate OR is_transferred_or_canceled
             OR missing_promise_flag OR bad_close_date_flag      THEN NULL
        WHEN closed_ts IS NOT NULL                               THEN closed_ts <= promise_due_ts
        WHEN promise_due_ts < TIMESTAMP '2026-12-08 23:59:59'     THEN FALSE
        ELSE NULL
    END;


ALTER TABLE clean.service_requests ADD PRIMARY KEY (unique_key);
CREATE INDEX ON clean.service_requests (created_ts);
CREATE INDEX ON clean.service_requests (department);

-- Data-quality summary (this output goes in the README)
SELECT
    COUNT(*)                                          AS total_requests,
    SUM(is_test_record::int)                          AS test_records,
    SUM(is_duplicate::int)                            AS duplicates,
    SUM(is_transferred_or_canceled::int)              AS transferred_or_canceled,
    SUM(is_open::int)                                 AS still_open,
    SUM(closed_at_intake_flag::int)                   AS closed_at_intake,
    SUM(bad_close_date_flag::int)                     AS close_before_open,
    SUM(missing_promise_flag::int)                    AS no_promise_given,
    SUM(unusual_promise_flag::int)                    AS unusual_promise,
    SUM(multi_district_flag::int)                     AS multi_district,
    SUM((council_district IS NULL)::int)              AS no_district,
    SUM((met_promise IS NOT NULL)::int)               AS measurable_for_on_time
FROM clean.service_requests;
