-- 04_analysis.sql
-- Business questions, answered with SQL. Each query's output is quoted in the
-- README. "On-time" = closed by the deadline promised to the resident.
-- Fiscal years run Oct-Sep; FY2021-FY2026 are complete, FY2027 is year-to-date.

-- ---------------------------------------------------------------------------
-- Q1. Is Dallas keeping its promises, and is it getting better?
-- ---------------------------------------------------------------------------
SELECT d.fiscal_year_label                                         AS fiscal_year,
       COUNT(*)                                                    AS requests,
       COUNT(f.met_promise)                                        AS measurable,
       ROUND(100.0 * AVG(f.met_promise::int), 1)                   AS on_time_pct,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY f.days_to_close)::numeric, 2) AS median_days_to_close,
       ROUND(PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY f.days_to_close)::numeric, 1) AS p90_days_to_close
FROM dw.fact_service_request f
JOIN dw.dim_date d ON d.date = f.created_date
WHERE NOT f.is_duplicate
  AND d.fiscal_year BETWEEN 2021 AND 2027
GROUP BY d.fiscal_year_label
ORDER BY d.fiscal_year_label;

-- ---------------------------------------------------------------------------
-- Q2. Which request types cause the most missed promises? (latest full year)
--     Ranked by NUMBER of late requests, because that is where extra crews or
--     process fixes would help the most residents.
-- ---------------------------------------------------------------------------
WITH by_type AS (
    SELECT dep.department,
           rt.request_category,
           MODE() WITHIN GROUP (ORDER BY f.promise_text)           AS usual_promise,
           COUNT(f.met_promise)                                    AS measurable,
           SUM((f.met_promise = FALSE)::int)                       AS late,
           AVG(f.met_promise::int)                                 AS on_time,
           PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY f.days_to_close) AS median_days
    FROM dw.fact_service_request f
    JOIN dw.dim_date d          ON d.date = f.created_date
    JOIN dw.dim_department dep  ON dep.department_key = f.department_key
    JOIN dw.dim_request_type rt ON rt.request_type_key = f.request_type_key
    WHERE d.fiscal_year = 2026
    GROUP BY dep.department, rt.request_category
)
SELECT department,
       request_category,
       usual_promise,
       measurable,
       ROUND(100.0 * on_time, 1)                                   AS on_time_pct,
       late,
       ROUND(100.0 * late / SUM(late) OVER (), 1)                  AS pct_of_all_late,
       ROUND(100.0 * SUM(late) OVER (ORDER BY late DESC) / SUM(late) OVER (), 1) AS cumulative_pct_late,
       ROUND(median_days::numeric, 2)                              AS median_days
FROM by_type
WHERE late > 0
ORDER BY late DESC
LIMIT 15;

-- ---------------------------------------------------------------------------
-- Q3. What if the two biggest problem areas reached 75% on-time? (FY2026)
-- ---------------------------------------------------------------------------
WITH base AS (
    SELECT (rt.request_category IN ('Code Concern', 'Parking - Report a Violation')) AS focus,
           f.met_promise
    FROM dw.fact_service_request f
    JOIN dw.dim_date d          ON d.date = f.created_date
    JOIN dw.dim_request_type rt ON rt.request_type_key = f.request_type_key
    WHERE d.fiscal_year = 2026 AND f.met_promise IS NOT NULL
)
SELECT COUNT(*)                                                     AS measurable_requests,
       ROUND(100.0 * SUM(focus::int) / COUNT(*), 1)                 AS focus_share_of_requests_pct,
       ROUND(100.0 * SUM((focus AND NOT met_promise)::int)
                   / SUM((NOT met_promise)::int), 1)                AS focus_share_of_late_pct,
       ROUND(100.0 * AVG(met_promise::int), 1)                      AS actual_on_time_pct,
       ROUND(100.0 * (SUM(CASE WHEN focus THEN 0 ELSE met_promise::int END)
                      + 0.75 * SUM(focus::int)) / COUNT(*), 1)      AS on_time_if_focus_at_75_pct
FROM base;

-- ---------------------------------------------------------------------------
-- Q4. Code Concern trend: improving, but still half late
-- ---------------------------------------------------------------------------
SELECT d.fiscal_year_label                                         AS fiscal_year,
       COUNT(*)                                                    AS requests,
       ROUND(100.0 * AVG(f.met_promise::int), 1)                   AS on_time_pct,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY f.days_to_close)::numeric, 2) AS median_days
FROM dw.fact_service_request f
JOIN dw.dim_date d          ON d.date = f.created_date
JOIN dw.dim_request_type rt ON rt.request_type_key = f.request_type_key
WHERE rt.request_category = 'Code Concern'
  AND d.fiscal_year BETWEEN 2021 AND 2027
GROUP BY d.fiscal_year_label
ORDER BY d.fiscal_year_label;

-- ---------------------------------------------------------------------------
-- Q5. Seasonality: does performance drop when volume peaks? (FY2021-FY2026)
-- ---------------------------------------------------------------------------
SELECT d.month_number,
       d.month_name,
       ROUND(COUNT(*) / 6.0)                                       AS avg_requests_per_month,
       ROUND(100.0 * AVG(f.met_promise::int), 1)                   AS on_time_pct,
       ROUND(COUNT(*) FILTER (WHERE rt.request_category = 'Code Concern') / 6.0) AS avg_code_concern_requests,
       ROUND(100.0 * AVG(f.met_promise::int) FILTER (WHERE rt.request_category = 'Code Concern'), 1) AS code_concern_on_time_pct
FROM dw.fact_service_request f
JOIN dw.dim_date d          ON d.date = f.created_date
JOIN dw.dim_request_type rt ON rt.request_type_key = f.request_type_key
WHERE d.fiscal_year BETWEEN 2021 AND 2026
GROUP BY d.month_number, d.month_name
ORDER BY d.month_number;

-- ---------------------------------------------------------------------------
-- Q6. Are the promises realistic? Flashing traffic signals before/after the
--     promise changed (window function finds each period's start and end).
-- ---------------------------------------------------------------------------
SELECT rt.request_type,
       f.promise_text,
       MIN(f.created_date)                                         AS first_seen,
       MAX(f.created_date)                                         AS last_seen,
       COUNT(*)                                                    AS requests,
       ROUND(100.0 * AVG(f.met_promise::int), 1)                   AS on_time_pct,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY f.days_to_close) * 24)::numeric, 1) AS median_hours_to_close
FROM dw.fact_service_request f
JOIN dw.dim_request_type rt ON rt.request_type_key = f.request_type_key
WHERE rt.request_category = 'Traffic Signal - Flashing'
  AND f.promise_text IS NOT NULL
GROUP BY rt.request_type, f.promise_text
HAVING COUNT(*) > 100
ORDER BY first_seen;

-- Q6b. Parking violations: how fast does the city actually respond? (FY2026)
SELECT COUNT(*)                                                     AS closed_requests,
       ROUND(100.0 * AVG((f.days_to_close * 24 <= 4)::int), 1)      AS within_4_hours_pct,
       ROUND(100.0 * AVG((f.days_to_close * 24 <= 8)::int), 1)      AS within_8_hours_pct,
       ROUND(100.0 * AVG((f.days_to_close * 24 <= 12)::int), 1)     AS within_12_hours_pct,
       ROUND(100.0 * AVG((f.days_to_close * 24 <= 24)::int), 1)     AS within_24_hours_pct
FROM dw.fact_service_request f
JOIN dw.dim_date d          ON d.date = f.created_date
JOIN dw.dim_request_type rt ON rt.request_type_key = f.request_type_key
WHERE rt.request_category = 'Parking - Report a Violation'
  AND d.fiscal_year = 2026
  AND f.met_promise IS NOT NULL
  AND f.closed_ts IS NOT NULL;

-- ---------------------------------------------------------------------------
-- Q7. Do some parts of the city wait longer? (council districts, FY2024-26)
--     RANK() orders districts from worst to best on-time rate.
-- ---------------------------------------------------------------------------
SELECT ds.district_name,
       COUNT(*)                                                    AS requests,
       ROUND(100.0 * AVG(f.met_promise::int), 1)                   AS on_time_pct,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY f.days_to_close)::numeric, 2) AS median_days,
       ROUND(100.0 * AVG(f.met_promise::int) FILTER (WHERE rt.request_category = 'Code Concern'), 1) AS code_concern_on_time_pct,
       RANK() OVER (ORDER BY AVG(f.met_promise::int))              AS worst_rank
FROM dw.fact_service_request f
JOIN dw.dim_date d          ON d.date = f.created_date
JOIN dw.dim_district ds     ON ds.council_district = f.council_district
JOIN dw.dim_request_type rt ON rt.request_type_key = f.request_type_key
WHERE d.fiscal_year BETWEEN 2024 AND 2026
  AND f.council_district <> 0
GROUP BY ds.district_name
ORDER BY on_time_pct;

-- ---------------------------------------------------------------------------
-- Q8. How do residents reach 311? (share of requests by channel group)
-- ---------------------------------------------------------------------------
SELECT d.fiscal_year_label                                         AS fiscal_year,
       ROUND(100.0 * AVG((c.channel_group = 'Phone')::int), 1)     AS phone_pct,
       ROUND(100.0 * AVG((c.channel_group = 'Digital')::int), 1)   AS digital_pct,
       ROUND(100.0 * AVG((c.channel_group = 'City-initiated / Other')::int), 1) AS city_initiated_pct
FROM dw.fact_service_request f
JOIN dw.dim_date d    ON d.date = f.created_date
JOIN dw.dim_channel c ON c.channel_key = f.channel_key
WHERE d.fiscal_year BETWEEN 2021 AND 2027
GROUP BY d.fiscal_year_label
ORDER BY d.fiscal_year_label;
