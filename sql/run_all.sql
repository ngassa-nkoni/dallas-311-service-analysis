-- run_all.sql
-- Rebuilds the whole database from the raw CSV files, in order.
-- Open SQL Shell (psql), connect to the dallas311 database,
-- then run:   \i 'C:/Users/<you>/Documents/Dallas311-Service-Analysis/sql/run_all.sql'
-- (Change the folder path below if your project lives somewhere else.)
\cd 'C:/Users/nnnga/Documents/Dallas311-Service-Analysis'
\timing on
\pset pager off
\i sql/01_load_raw.sql
\i sql/02_clean.sql
\i sql/03_star_schema.sql
\i sql/04_analysis.sql
\i sql/05_export_for_powerbi.sql
