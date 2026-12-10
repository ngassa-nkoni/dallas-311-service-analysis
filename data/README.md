# Data

| Folder | What's in it | In this repo? |
|---|---|---|
| `raw/` | 76 monthly CSVs pulled from the City of Dallas API (~900 MB) | No (too large) - run `python python/extract_311.py` |
| `clean/` | Star schema exported from PostgreSQL by `sql/05_export_for_powerbi.sql` | Dimension tables only; the 210 MB fact table is rebuilt by `sql/run_all.sql` |
| `sample/` | First 40,000 rows of the fact table, so you can see its shape | Yes |

Source: [City of Dallas Open Data - 311 Service Requests October 1, 2020 to Present](https://www.dallasopendata.com/d/d7e7-envw) (public data).
