"""Render the README charts straight from the SQL results (run `python run_analysis.py` first).

    python scripts/make_charts.py
"""
import csv
from pathlib import Path

import plotly
import plotly.graph_objects as go
from kaleido.scopes.plotly import PlotlyScope

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "results"
OUT = ROOT / "docs" / "images"
OUT.mkdir(parents=True, exist_ok=True)
SCOPE = PlotlyScope(plotlyjs=str(Path(plotly.__file__).parent / "package_data" / "plotly.min.js"))
BLUE, GREY = "#2563eb", "#94a3b8"


def rows(name):
    with open(RES / f"{name}.csv", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def save(fig, name, title, note):
    fig.update_layout(title=dict(text=f"{title}<br><sup>{note}</sup>", x=0.02), template="plotly_white",
                      font=dict(family="Inter, Arial", size=14, color="#0f172a"),
                      margin=dict(l=70, r=30, t=90, b=60), showlegend=False)
    (OUT / name).write_bytes(SCOPE.transform(fig.to_plotly_json(), format="png", width=900, height=480, scale=2))
    print("wrote", OUT / name)


# 1. Monthly revenue with the 3-month moving average
m = rows("03_monthly_trend")
fig = go.Figure()
fig.add_bar(x=[r["month"] for r in m], y=[float(r["revenue"]) for r in m], marker_color="#bfdbfe", name="Revenue")
fig.add_scatter(x=[r["month"] for r in m], y=[float(r["moving_avg_3m"]) for r in m], line=dict(color=BLUE, width=3),
                name="3-month moving average")
fig.update_yaxes(title="Revenue ($)", rangemode="tozero")
fig.update_xaxes(title=None, dtick="M6")
save(fig, "monthly_revenue.png", "Monthly revenue is flat at about $37.62, with short spikes",
     "Bars: revenue per month. Line: 3-month moving average (AVG ... OVER ROWS BETWEEN 2 PRECEDING)")

# 2. Country Pareto
c = rows("04_country_pareto")
fig = go.Figure()
fig.add_bar(x=[r["country"] for r in c], y=[float(r["revenue"]) for r in c],
            marker_color=[BLUE if float(r["cumulative_pct"]) <= 52.1 else GREY for r in c])
fig.add_scatter(x=[r["country"] for r in c], y=[float(r["cumulative_pct"]) for r in c], yaxis="y2",
                line=dict(color="#0f172a", width=2), mode="lines+markers")
fig.update_layout(yaxis=dict(title="Revenue ($)"),
                  yaxis2=dict(title="Cumulative share", overlaying="y", side="right", range=[0, 105], ticksuffix="%"))
fig.update_xaxes(tickangle=-45)
save(fig, "country_pareto.png", "4 of 24 countries bring in half of the revenue",
     "Blue: USA, Canada, France and Brazil (52.1% together). Line: cumulative share, SUM(...) OVER (ORDER BY revenue DESC)")

# 3. Genre share
g = rows("07_genres")[:8][::-1]
fig = go.Figure(go.Bar(y=[r["genre"] for r in g], x=[float(r["share_pct"]) for r in g], orientation="h",
                       marker_color=[BLUE if r["genre"] == "Rock" else GREY for r in g],
                       text=[f'{float(r["share_pct"]):.1f}%' for r in g], textposition="outside"))
fig.update_xaxes(title="Share of revenue", ticksuffix="%", range=[0, 42])
save(fig, "genre_share.png", "Rock alone is 35.5% of revenue", "Top 8 genres by share of total revenue")
