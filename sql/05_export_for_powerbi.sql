-- 05_export_for_powerbi.sql
-- Exports the star schema to CSV files in data/clean/ so the Power BI report
-- can be opened anywhere. (The report can also connect to PostgreSQL directly;
-- see README "Connect Power BI to PostgreSQL".)
-- met_promise is exported as 1 / 0 / blank so DAX can average it.

\copy (SELECT * FROM dw.dim_date ORDER BY date) TO 'data/clean/dim_date.csv' WITH (FORMAT csv, HEADER true)
\copy (SELECT * FROM dw.dim_department ORDER BY department_key) TO 'data/clean/dim_department.csv' WITH (FORMAT csv, HEADER true)
\copy (SELECT * FROM dw.dim_request_type ORDER BY request_type_key) TO 'data/clean/dim_request_type.csv' WITH (FORMAT csv, HEADER true)
\copy (SELECT * FROM dw.dim_channel ORDER BY channel_key) TO 'data/clean/dim_channel.csv' WITH (FORMAT csv, HEADER true)
\copy (SELECT * FROM dw.dim_district ORDER BY council_district) TO 'data/clean/dim_district.csv' WITH (FORMAT csv, HEADER true)
\copy (SELECT service_request_number, created_date, department_key, request_type_key, channel_key, council_district, priority, status, promise_text, days_to_close, CASE WHEN met_promise THEN 1 WHEN NOT met_promise THEN 0 END AS met_promise, is_open::int AS is_open, is_duplicate::int AS is_duplicate FROM dw.fact_service_request ORDER BY created_ts) TO 'data/clean/fact_service_request.csv' WITH (FORMAT csv, HEADER true)
