# Power BI Build Guide: Dallas 311 Report

## 1. Get the data
**Option A (no password needed):** Home → Get data → Text/CSV → load these 6 files from `data/clean/`:
`fact_service_request`, `dim_date`, `dim_department`, `dim_request_type`, `dim_channel`, `dim_district`.

**Option B (live database):** Home → Get data → PostgreSQL database → Server `localhost`, Database `dallas311` → enter your PostgreSQL username and password → pick the 6 tables in the `dw` schema.

In Power Query, check the types: `created_date` and `date` = Date, `days_to_close` = Decimal number, and `met_promise`, `is_open`, `is_duplicate` = Whole number.

## 2. Model (Model view)
Create these relationships, all many-to-one with a single filter direction, from the fact table to each dimension:

| fact_service_request | → | dimension |
|---|---|---|
| created_date | → | dim_date[date] |
| department_key | → | dim_department[department_key] |
| request_type_key | → | dim_request_type[request_type_key] |
| channel_key | → | dim_channel[channel_key] |
| council_district | → | dim_district[council_district] |

Then mark `dim_date` as the date table (Table tools → Mark as date table → `date`).
Sort `dim_date[month_name]` by `month_number`.

## 3. Measures (create a table called `_Measures` and add these)

```DAX
Requests = COUNTROWS ( fact_service_request )

Requests (excl. duplicates) =
CALCULATE ( [Requests], fact_service_request[is_duplicate] = 0 )

Measurable Requests = COUNT ( fact_service_request[met_promise] )

On-Time % = AVERAGE ( fact_service_request[met_promise] )

Late Requests =
CALCULATE ( [Measurable Requests], fact_service_request[met_promise] = 0 )

Median Days to Close = MEDIAN ( fact_service_request[days_to_close] )

On-Time % PY =
CALCULATE ( [On-Time %], SAMEPERIODLASTYEAR ( dim_date[date] ) )

On-Time % vs PY (pts) =
IF ( NOT ISBLANK ( [On-Time % PY] ), ( [On-Time %] - [On-Time % PY] ) * 100 )

Share of All Late =
DIVIDE ( [Late Requests], CALCULATE ( [Late Requests], ALL ( dim_request_type ) ) )

Open Overdue =
CALCULATE ( [Requests], fact_service_request[is_open] = 1, fact_service_request[met_promise] = 0 )

Target On-Time = 0.75
```
Format: On-Time %, On-Time % PY and Share of All Late as percentages with 1 decimal place.
Check: in a card filtered to FY2026, On-Time % must show **64.1%** (matches SQL Q1).

## 4. Pages (theme: light; blue #257de0 for the main series, gray #c4c4c4 for context, orange #f47230 only for highlights)

**Page 1: Executive Summary**
- Slicer: `dim_date[fiscal_year_label]` (single select, default FY2026).
- KPI cards: On-Time %, On-Time % vs PY (pts), Requests, Median Days to Close, Open Overdue.
- Line chart: On-Time % by fiscal_year_label (FY2021-FY2026), with a constant line at 75% labeled "Target".
- Text box: the 3 key findings from the README.

**Page 2: Where Promises Are Missed**
- Bar chart: Late Requests by `dim_request_type[request_category]`, Top N = 10, with the top 2 in blue and the rest gray.
- Table: department, request_category, typical_promise, Measurable Requests, On-Time %, Late Requests, Share of All Late, Median Days to Close. Conditional formatting (data bars) on Late Requests.
- Slicer: department.

**Page 3: Seasonality & Trends**
- Column chart: Requests by month_name (avg across years, or filtered by fiscal year).
- Line chart: On-Time % by month_name.
- Keep these as two separate visuals stacked vertically. Never use a dual axis.
- Slicer: request_category (default "Code Concern").

**Page 4: Districts & Channels**
- Bar chart: On-Time % by district_name, sorted ascending.
- Stacked 100% column chart: Requests by fiscal year and `dim_channel[channel_group]`.
- Optional: filled map is not used (district boundaries aren't in the data); the bar chart is clearer.

**Page 5: Promise Check (the traffic-signal story)**
- Filter: request_category = "Traffic Signal - Flashing".
- Clustered column chart: On-Time % by `promise_text`.
- Card: Median Days to Close × 24, labeled "Median hours".

## 5. Save & export
- Save as `powerbi/Dallas311_Service_Performance.pbix`.
- File → Export → Export to PDF, saved as `powerbi/Dallas311_Service_Performance.pdf`. Each page becomes an image for the README and portfolio.
