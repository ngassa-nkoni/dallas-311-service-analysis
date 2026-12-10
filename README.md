# Is Dallas Keeping Its 311 Promises?
**An end-to-end analysis of 2.7 million City of Dallas service requests (Oct 2020 - Dec 2026)**

Python (API extraction) · PostgreSQL · SQL (CTEs, window functions, percentiles) · Star-schema data modeling · Power BI · Data quality

![On-time trend](images/01_on_time_trend.png)

---

## The question

When a Dallas resident reports a pothole, a loose dog, or a code violation through 311, the city gives them a promise: *"4 Hours," "3 Business Days," "10 Business Days."* I wanted to know:

1. **How often does Dallas actually keep that promise?** Is it getting better?
2. **Which requests are missing it the most**, and where would extra crews or a process fix help the most residents?
3. **Are the promises themselves realistic?**

I treated the City of Dallas like a business with 1.3 million customers and measured its on-time delivery the same way you would for support tickets, insurance claims or deliveries.

## Key findings

| | |
|---|---|
| **64.1%** | of FY2026 requests were closed by the promised time, up from 57.0% in FY2021 |
| **54.6%** | of all late requests in FY2026 came from just two request types: *Code Concern* and *Parking Violations* (38.4% of measurable requests) |
| **74.1%** | the city-wide on-time rate if those two request types reached 75%, a 10-point gain from fixing two processes |
| **88% → 2% → 97%** | on-time rate for flashing traffic signals as the promise moved from 1 business day → 6 hours → 2 business days |

**1. Two request types drive most of the misses.**
"Code Concern" (Code Compliance) alone produced 56,707 late requests in FY2026, or 40% of every missed promise in the city. Parking violation reports have a 4-hour promise that was met only 40.6% of the time.

![Late requests by type](images/02_late_requests_by_type.png)

**2. Code Concern is improving, but it falls behind every summer.**
On-time rose from 42.0% (FY2021) to 51.4% (FY2026), and the median time to close dropped from 10.1 to 5.8 days. But from April to September the volume climbs to about 10,500-11,800 requests a month (vs. about 7,300 in December) and on-time falls to 44-48%.

![Code Concern seasonality](images/04_code_concern_seasonality.png)

**3. Some promises don't match how long the work actually takes.**
In October 2024 the promise for a flashing traffic signal tightened from 1 business day to 6 hours, but the median repair took about 27 hours, so on-time collapsed from 88% to 2%. In October 2026 the city reset it to 2 business days and on-time jumped to 97%. Parking reports show the same gap today: 40.6% are closed within the 4-hour promise, but 61.5% are closed within 12 hours.

![Traffic signal promise](images/03_traffic_signal_promise.png)

**4. Where you live matters less than what you report.**
Across the 14 council districts, FY2024-26 on-time rates only range from 58.0% to 63.7%. The gaps come from the type of request, not the neighborhood.

## Recommendations

1. **Add seasonal capacity to Code Compliance from April to September**, the months when Code Concern volume runs up to about 60% above the December low and on-time drops to 44-48%.
2. **Fix parking enforcement response or reset the promise.** Either staff to meet 4 hours, or set a promise the city can keep (about 12 hours). The traffic-signal reset shows a realistic promise can move on-time from 2% to 97%.
3. **Review every promise once a year against actual repair times.** Low on-time request types to start with: Chronic Noise Complaint (18.1%), Traffic Sign Maintenance (28.3%), Extra Police Patrol (27.1%).
4. **Track the goal as one number:** bring Code Concern and Parking to 75% on-time, which lifts the city-wide rate from 64.1% to about 74%.

## Power BI report
`powerbi/Dallas311_Service_Performance.pbix` (3 pages, built on the star schema below)

| Page | What it shows |
|---|---|
| **Executive Summary** | Fiscal-year slicer, KPI cards (On-Time %, change vs prior year, median days to close, late requests), the 6-year on-time trend against a 75% target, and the top 10 request types by late requests |
| **Seasonality** | Code Concern requests per month and on-time rate by month (FY2021-FY2026) |
| **Promise Check** | Flashing traffic signals: on-time rate and median repair hours under each promise |

![Executive Summary](images/dashboard_1_executive_summary.png)

<details><summary>More report pages</summary>

![Seasonality](images/dashboard_2_seasonality.png)
![Promise Check](images/dashboard_3_promise_check.png)

</details>

The full report is also in [`powerbi/Dallas311_Service_Performance.pdf`](powerbi/Dallas311_Service_Performance.pdf).

**Model:** 1 fact table (2.7M rows) + 5 dimensions, one-to-many relationships with single-direction filters, `dim_date` marked as the date table.
**DAX:** 13 measures, including `On-Time % = AVERAGE(met_promise)`, `On-Time % PY` (SAMEPERIODLASTYEAR), `Share of All Late` (DIVIDE + ALL), and `Median Days to Close`.
**Design choices:** the fiscal-year slicer is set *not* to filter the trend chart, so the 6-year trend is always visible. I removed the request-number column from the model (2.7M unique values) to keep the file small and fast; it's still in PostgreSQL and the CSV.

## How I built it

```
Dallas Open Data API  ->  Python  ->  CSV (76 monthly files)  ->  PostgreSQL
   (2.7M requests)     extract_311.py      data/raw/           raw -> clean -> dw (star schema)
                                                                         |
                                       SQL analysis (04)  <--------------+--------------> Power BI report
```

| Step | File | What it does |
|---|---|---|
| Extract | `python/extract_311.py` | Pulls every request from the City of Dallas Socrata API (dataset `d7e7-envw`), one month at a time, with paging and retries. No API key needed. |
| Load | `sql/01_load_raw.sql` | Loads all 76 files into `raw.service_requests` exactly as published. Check: 2,732,901 rows, 2,732,901 unique keys. |
| Clean | `sql/02_clean.sql` | Types every column, merges renamed departments, turns "4 Business Days" into a real deadline, and **flags** data problems instead of deleting them. |
| Model | `sql/03_star_schema.sql` | Builds a star schema: `fact_service_request` + date, department, request type, channel and district dimensions. |
| Analyze | `sql/04_analysis.sql` | Eight business questions answered in SQL. Full output: `docs/analysis_results.txt`. |
| Export | `sql/05_export_for_powerbi.sql` | Writes the star schema to `data/clean/` for Power BI. |
| Charts | `python/make_charts.py` | The README charts, built from the exported tables. |
| Dashboard | `powerbi/` | Power BI report (see below). |

### How "on time" is measured
- **Deadline** = the promise given to the resident (ERT). Hours are added exactly; calendar days end at 11:59 PM; business days skip weekends.
- **On time** = closed on or before that deadline. A request that is still open and past its deadline counts as **late**.
- **Not counted:** test records, duplicates, requests transferred to another agency or canceled, requests with no promise, and open requests that aren't due yet.
- Fiscal years follow the City of Dallas (Oct 1 - Sep 30). FY2021-FY2026 are complete; FY2027 is year-to-date.

### Data quality (found and flagged in `02_clean.sql`)

| Issue | Rows | How I handled it |
|---|---:|---|
| Staff test records ("TEST CRM", "Test SR") | 787 | Kept in `clean`, excluded from reporting |
| Duplicates | 61,828 | Excluded from on-time and volume trends |
| Transferred / canceled | 115,237 | Excluded from on-time (not the city's work) |
| No promise given | 73,880 | Excluded from on-time |
| Closed at the moment it was created | 63,951 | Kept and flagged (often info-only requests) |
| Closed before it was opened | 2 | Excluded from on-time |
| Department renamed over time (e.g. "Sanitation Services") | 6 names | Merged to current names |
| Request type renamed (e.g. "...- TRN" -> "...- TPW") | - | Grouped into one `request_category` |
| Request listed in 2-3 council districts | 580 | First district kept, flagged |

**2,479,785** requests are measurable for on-time performance.

### Limitations
- City holidays are not removed from business-day deadlines, so a few deadlines are slightly stricter than the city's.
- "Closed" in the data means the city closed the ticket. It doesn't prove the problem was fixed to the resident's satisfaction.
- The city also stores an internal due date that often differs from the promise to residents. I measured against the resident's promise on purpose; using the internal date would give different numbers.
- Data was pulled on December 8, 2026.

## Run it yourself
1. Install PostgreSQL (includes pgAdmin) and Python 3.
2. `python python/extract_311.py` downloads the data (about 900 MB).
3. In pgAdmin, run `sql/00_create_database.sql`. Then open **SQL Shell (psql)**, connect to `dallas311`, and run `\i 'C:/path/to/project/sql/run_all.sql'` (edit the folder path at the top of `run_all.sql` first). The full build takes about 15 minutes.
4. `python python/make_charts.py` rebuilds the charts.
5. Open `powerbi/Dallas311_Service_Performance.pbix` in Power BI Desktop. It reads the CSVs in `data/clean/`; if your project folder is somewhere else, update the file paths in Power Query (Transform data → each query → Source).

**Data source:** [City of Dallas Open Data - 311 Service Requests October 1, 2020 to Present](https://www.dallasopendata.com/d/d7e7-envw)

*Nkoni Ngassa · M.S. Data Science, Newman University*
