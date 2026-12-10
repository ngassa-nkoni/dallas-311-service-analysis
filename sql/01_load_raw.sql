-- 01_load_raw.sql
-- Loads the monthly CSV files from data/raw into a raw table, exactly as the
-- City of Dallas published them (every column as text, nothing changed).
-- Keeping an untouched raw copy means every cleaning step later is traceable.
-- Run from the project folder (run_all.sql does the \cd for you).

\encoding UTF8
DROP SCHEMA IF EXISTS raw CASCADE;
CREATE SCHEMA raw;

CREATE TABLE raw.service_requests (
    service_request_number           text,
    unique_key                       text,
    address                          text,
    city_council_district            text,
    department                       text,
    service_request_type             text,
    ert_estimated_response_time      text,
    overall_service_request_due_date text,
    status                           text,
    created_date                     text,
    update_date                      text,
    closed_date                      text,
    outcome                          text,
    priority                         text,
    method_received_description      text,
    lat_location                     text
);

\copy raw.service_requests FROM 'data/raw/311_2020_09.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2020_10.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2020_11.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2020_12.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2021_01.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2021_02.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2021_03.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2021_04.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2021_05.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2021_06.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2021_07.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2021_08.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2021_09.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2021_10.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2021_11.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2021_12.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2022_01.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2022_02.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2022_03.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2022_04.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2022_05.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2022_06.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2022_07.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2022_08.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2022_09.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2022_10.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2022_11.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2022_12.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2023_01.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2023_02.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2023_03.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2023_04.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2023_05.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2023_06.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2023_07.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2023_08.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2023_09.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2023_10.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2023_11.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2023_12.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2024_01.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2024_02.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2024_03.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2024_04.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2024_05.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2024_06.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2024_07.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2024_08.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2024_09.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2024_10.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2024_11.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2024_12.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2025_01.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2025_02.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2025_03.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2025_04.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2025_05.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2025_06.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2025_07.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2025_08.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2025_09.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2025_10.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2025_11.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2025_12.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2026_01.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2026_02.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2026_03.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2026_04.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2026_05.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2026_06.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2026_07.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2026_08.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2026_09.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2026_10.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2026_11.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy raw.service_requests FROM 'data/raw/311_2026_12.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- Sanity check: should be 2,732,901 rows and no duplicate keys.
SELECT COUNT(*)                   AS total_rows,
       COUNT(DISTINCT unique_key) AS distinct_keys
FROM raw.service_requests;
