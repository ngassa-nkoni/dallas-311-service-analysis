-- 03_star_schema.sql
-- Builds a star schema in the "dw" (data warehouse) schema for Power BI:
--
--            dim_date      dim_department
--                \            /
--          fact_service_request ---- dim_request_type
--                /            \
--      dim_district          dim_channel
--
-- One fact row per service request; small dimension tables describe it.
-- Power BI performs best (and DAX stays simple) with this shape.

DROP SCHEMA IF EXISTS dw CASCADE;
CREATE SCHEMA dw;

-- ---------- Dimensions ----------

CREATE TABLE dw.dim_department AS
SELECT ROW_NUMBER() OVER (ORDER BY department)::int AS department_key,
       department
FROM (SELECT DISTINCT department FROM clean.service_requests) d;

CREATE TABLE dw.dim_request_type AS
SELECT ROW_NUMBER() OVER (ORDER BY request_type)::int AS request_type_key,
       request_type,
       MIN(request_category)                            AS request_category,
       -- most common promise for this request type, e.g. "4 Business Days"
       MODE() WITHIN GROUP (ORDER BY ert_text)          AS typical_promise
FROM clean.service_requests
WHERE NOT is_test_record
GROUP BY request_type;

CREATE TABLE dw.dim_channel AS
SELECT ROW_NUMBER() OVER (ORDER BY channel)::int AS channel_key,
       channel,
       CASE WHEN channel IN ('API', '311-App', 'Web', 'Email') THEN 'Digital'
            WHEN channel = 'Phone'                                THEN 'Phone'
            ELSE 'City-initiated / Other' END        AS channel_group
FROM (SELECT DISTINCT channel FROM clean.service_requests) c;

CREATE TABLE dw.dim_district AS
SELECT district AS council_district,
       'District ' || district AS district_name
FROM GENERATE_SERIES(1, 14) AS district;
INSERT INTO dw.dim_district VALUES (0, 'Unassigned');

CREATE TABLE dw.dim_date AS
SELECT d::date                                         AS date,
       EXTRACT(YEAR FROM d)::int                       AS year,
       EXTRACT(MONTH FROM d)::int                      AS month_number,
       TO_CHAR(d, 'Mon')                               AS month_name,
       DATE_TRUNC('month', d)::date                    AS month_start,
       EXTRACT(ISODOW FROM d)::int                     AS weekday_number,
       TO_CHAR(d, 'Dy')                                AS weekday_name,
       (EXTRACT(ISODOW FROM d) >= 6)                   AS is_weekend,
       EXTRACT(YEAR FROM d)::int
         + CASE WHEN EXTRACT(MONTH FROM d) >= 10 THEN 1 ELSE 0 END AS fiscal_year,
       'FY' || (EXTRACT(YEAR FROM d)::int
         + CASE WHEN EXTRACT(MONTH FROM d) >= 10 THEN 1 ELSE 0 END) AS fiscal_year_label
FROM GENERATE_SERIES(DATE '2020-09-01', DATE '2026-12-31', INTERVAL '1 day') AS d;

-- ---------- Fact ----------

CREATE TABLE dw.fact_service_request AS
SELECT
    s.unique_key,
    s.service_request_number,
    s.created_ts::date                       AS created_date,
    s.created_ts,
    s.closed_ts,
    s.promise_due_ts,
    dep.department_key,
    rt.request_type_key,
    ch.channel_key,
    COALESCE(s.council_district, 0)          AS council_district,
    s.priority,
    s.status,
    s.ert_text                               AS promise_text,
    s.promise_days_approx,
    s.days_to_close,
    s.met_promise,
    s.is_open,
    s.is_duplicate,
    s.is_transferred_or_canceled,
    s.closed_at_intake_flag,
    s.latitude,
    s.longitude
FROM clean.service_requests s
JOIN dw.dim_department   dep ON dep.department  = s.department
JOIN dw.dim_request_type rt  ON rt.request_type = s.request_type
JOIN dw.dim_channel      ch  ON ch.channel      = s.channel
WHERE NOT s.is_test_record;   -- test records are kept in clean.* but left out of reporting

ALTER TABLE dw.fact_service_request ADD PRIMARY KEY (unique_key);
CREATE INDEX ON dw.fact_service_request (created_date);
CREATE INDEX ON dw.fact_service_request (department_key);
CREATE INDEX ON dw.fact_service_request (request_type_key);

-- Row counts: fact must equal clean table minus test records (no rows lost in joins)
SELECT (SELECT COUNT(*) FROM clean.service_requests WHERE NOT is_test_record) AS clean_rows,
       (SELECT COUNT(*) FROM dw.fact_service_request)   AS fact_rows,
       (SELECT COUNT(*) FROM dw.dim_department)         AS departments,
       (SELECT COUNT(*) FROM dw.dim_request_type)       AS request_types,
       (SELECT COUNT(*) FROM dw.dim_channel)            AS channels;
