"""
make_charts.py
Builds the static charts used in the README from the exported star schema
(data/clean/*.csv). Run from the project folder:  python python/make_charts.py
Needs: pandas, matplotlib
"""
import os
import pandas as pd
import matplotlib.pyplot as plt

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLEAN = os.path.join(ROOT, "data", "clean")
OUT = os.path.join(ROOT, "images")

BLUE, ORANGE, GRAY = "#257de0", "#f47230", "#c4c4c4"
INK, INK2 = "#191919", "#666666"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11, "text.color": INK,
                     "axes.labelcolor": INK2, "xtick.color": INK2, "ytick.color": INK2,
                     "axes.edgecolor": "#d9d9d9", "axes.spines.top": False,
                     "axes.spines.right": False})

fact = pd.read_csv(os.path.join(CLEAN, "fact_service_request.csv"),
                   usecols=["created_date", "request_type_key", "days_to_close",
                            "met_promise", "is_duplicate", "promise_text"])
dates = pd.read_csv(os.path.join(CLEAN, "dim_date.csv"),
                    usecols=["date", "fiscal_year", "month_number", "month_name"])
types = pd.read_csv(os.path.join(CLEAN, "dim_request_type.csv"))
df = (fact.merge(dates, left_on="created_date", right_on="date")
          .merge(types, on="request_type_key"))


def save(fig, name):
    fig.savefig(os.path.join(OUT, name), dpi=160, bbox_inches="tight", facecolor="white")
    plt.close(fig)
    print("saved", name)


# 1. On-time rate by fiscal year -------------------------------------------
fy = (df[(df.is_duplicate == 0) & df.fiscal_year.between(2021, 2026)]
      .groupby("fiscal_year").met_promise.mean() * 100)
fig, ax = plt.subplots(figsize=(8, 4))
ax.plot(fy.index, fy.values, color=BLUE, lw=2, marker="o", ms=8,
        markeredgecolor="white", markeredgewidth=2)
for x in (fy.index[0], fy.index[-1]):
    ax.annotate(f"{fy[x]:.1f}%", (x, fy[x]), textcoords="offset points",
                xytext=(0, 10), ha="center", fontweight="bold")
ax.set_xticks(fy.index, [f"FY{y}" for y in fy.index])
ax.set_ylim(40, 80)
ax.set_ylabel("Requests closed by the promised time (%)")
ax.yaxis.grid(True, color="#eeeeee"); ax.set_axisbelow(True)
ax.set_title("Dallas keeps about 2 in 3 of its 311 promises - up from 57%",
             loc="left", fontweight="bold")
save(fig, "01_on_time_trend.png")

# 2. Where the late requests come from (FY2026) ------------------------------
fy26 = df[(df.fiscal_year == 2026) & df.met_promise.notna()]
late = (fy26[fy26.met_promise == 0].groupby("request_category").size()
        .sort_values(ascending=False).head(10))
share = late / (fy26.met_promise == 0).sum() * 100
fig, ax = plt.subplots(figsize=(8, 5))
colors = [BLUE if i < 2 else GRAY for i in range(len(late))]
ax.barh(late.index[::-1], late.values[::-1], color=colors[::-1], height=0.6)
for i, (name, v) in enumerate(zip(late.index[::-1], late.values[::-1])):
    ax.text(v + 600, i, f"{v:,}  ({share[name]:.0f}%)", va="center", color=INK2, fontsize=10)
ax.set_xlabel("Late requests, FY2026")
ax.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:,.0f}"))
ax.set_xlim(0, late.max() * 1.25)
ax.spines["left"].set_visible(False); ax.tick_params(axis="y", length=0)
ax.set_title("Two request types cause more than half of all missed promises",
             loc="left", fontweight="bold")
save(fig, "02_late_requests_by_type.png")

# 3. Flashing traffic signals: same work, different promise --------------------
sig = df[(df.request_category == "Traffic Signal - Flashing") & df.promise_text.notna()]
periods = [("1 Business Days", "Until Sep 2024\npromise: 1 business day"),
           ("6 Hours", "Oct 2024 - Sep 2026\npromise: 6 hours"),
           ("2 Business Days", "Since Oct 2026\npromise: 2 business days")]
vals, hrs = [], []
for p, _ in periods:
    s = sig[sig.promise_text == p]
    vals.append(s.met_promise.mean() * 100)
    hrs.append(s.days_to_close.median() * 24)
fig, ax = plt.subplots(figsize=(8, 4))
bars = ax.bar([lbl for _, lbl in periods], vals, color=[BLUE, ORANGE, BLUE], width=0.55)
for b, v, h in zip(bars, vals, hrs):
    ax.text(b.get_x() + b.get_width() / 2, v + 2, f"{v:.0f}% on time\nmedian fix {h:.0f} hrs",
            ha="center", va="bottom", fontsize=10)
ax.set_ylim(0, 125); ax.set_yticks([0, 25, 50, 75, 100])
ax.set_ylabel("On-time rate (%)")
ax.set_title("Flashing traffic signals: a 6-hour promise crews could not meet",
             loc="left", fontweight="bold")
save(fig, "03_traffic_signal_promise.png")

# 4. Code Concern seasonality (two panels, shared months) ----------------------
cc = df[(df.request_category == "Code Concern") & df.fiscal_year.between(2021, 2026)]
by_m = cc.groupby(["month_number", "month_name"]).agg(
    volume=("met_promise", "size"), on_time=("met_promise", "mean")).reset_index()
by_m["volume"] = by_m.volume / 6
fig, (a1, a2) = plt.subplots(2, 1, figsize=(8, 5.5), sharex=True)
summer = by_m.month_number.between(4, 9)
a1.bar(by_m.month_name, by_m.volume, color=[BLUE if s else GRAY for s in summer], width=0.6)
a1.set_ylabel("Avg requests / month")
a1.set_title("Code Concern: more requests Apr-Sep, and fewer kept promises",
             loc="left", fontweight="bold")
a2.plot(by_m.month_name, by_m.on_time * 100, color=BLUE, lw=2, marker="o", ms=7,
        markeredgecolor="white", markeredgewidth=2)
a2.set_ylabel("On-time (%)"); a2.set_ylim(35, 60)
a2.yaxis.grid(True, color="#eeeeee"); a2.set_axisbelow(True)
save(fig, "04_code_concern_seasonality.png")
