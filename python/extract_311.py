"""
extract_311.py
Pulls every City of Dallas 311 service request (Oct 2020 - today) from the
Dallas Open Data API (Socrata dataset d7e7-envw) and saves one CSV per month
in data/raw/.

No API key needed. Uses only the Python standard library.
Run from the project folder:  python python/extract_311.py
"""
import os
import time
import urllib.parse
import urllib.request
from datetime import date

BASE_URL = "https://www.dallasopendata.com/resource/d7e7-envw.csv"
COLUMNS = [
    "service_request_number", "unique_key", "address", "city_council_district",
    "department", "service_request_type", "ert_estimated_response_time",
    "overall_service_request_due_date", "status", "created_date",
    "update_date", "closed_date", "outcome", "priority",
    "method_received_description", "lat_location",
]
PAGE_SIZE = 50000
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "raw")


def month_starts(start, end):
    """Yield the first day of every month from start up to end."""
    y, m = start.year, start.month
    while date(y, m, 1) <= end:
        yield date(y, m, 1)
        m += 1
        if m == 13:
            y, m = y + 1, 1


def next_month(d):
    return date(d.year + 1, 1, 1) if d.month == 12 else date(d.year, d.month + 1, 1)


def fetch(params, tries=5):
    url = BASE_URL + "?" + urllib.parse.urlencode(params)
    for attempt in range(tries):
        try:
            with urllib.request.urlopen(url, timeout=120) as r:
                return r.read().decode("utf-8")
        except Exception as e:  # network hiccup: wait and retry
            print(f"   retry {attempt + 1} after error: {e}")
            time.sleep(5 * (attempt + 1))
    raise RuntimeError("API request failed: " + url)


def download_month(month):
    path = os.path.join(OUT_DIR, f"311_{month:%Y_%m}.csv")
    if os.path.exists(path):
        print(f"{month:%Y-%m}: already downloaded, skipping")
        return
    where = (f"created_date >= '{month}T00:00:00' AND "
             f"created_date < '{next_month(month)}T00:00:00'")
    rows, offset, header = [], 0, None
    while True:
        text = fetch({"$select": ",".join(COLUMNS), "$where": where,
                      "$order": "created_date, unique_key",
                      "$limit": PAGE_SIZE, "$offset": offset})
        lines = text.splitlines()
        header, page = lines[0], lines[1:]
        rows.extend(page)
        if len(page) < PAGE_SIZE:
            break
        offset += PAGE_SIZE
    tmp = path + ".part"
    with open(tmp, "w", encoding="utf-8", newline="\n") as f:
        f.write(header + "\n")
        f.write("\n".join(rows) + ("\n" if rows else ""))
    os.replace(tmp, path)
    print(f"{month:%Y-%m}: {len(rows):,} rows")


if __name__ == "__main__":
    os.makedirs(OUT_DIR, exist_ok=True)
    for m in month_starts(date(2020, 9, 1), date.today()):
        download_month(m)
    print("Done.")
