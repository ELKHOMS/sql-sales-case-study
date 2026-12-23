"""Every query runs, and its numbers reconcile with independent Python/pandas calculations."""
import sqlite3
import sys
from pathlib import Path

import pandas as pd
import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
import run_analysis as R  # noqa: E402


@pytest.fixture(scope="module")
def conn():
    c = R.connect()
    yield c
    c.close()


@pytest.fixture(scope="module")
def res(conn):
    return {p.stem: pd.read_sql_query(p.read_text(encoding="utf-8"), conn) for p in R.queries()}


@pytest.fixture(scope="module")
def raw(conn):
    q = lambda s: pd.read_sql_query(s, conn)  # noqa: E731
    return {
        "inv": q("SELECT * FROM Invoice"),
        "lines": q("SELECT il.*, t.GenreId, g.Name AS genre FROM InvoiceLine il "
                   "JOIN Track t USING (TrackId) JOIN Genre g USING (GenreId)"),
        "cust": q("SELECT * FROM Customer"),
    }


def test_all_queries_run_and_return_rows(res):
    assert len(res) == 14
    for name, df in res.items():
        assert len(df) > 0, name


def test_database_is_opened_read_only(conn):
    with pytest.raises(sqlite3.OperationalError):
        conn.execute("DELETE FROM Invoice")


def test_invoice_totals_equal_their_lines(raw):
    by_line = raw["lines"].assign(v=lambda d: d.UnitPrice * d.Quantity).groupby("InvoiceId").v.sum()
    assert (raw["inv"].set_index("InvoiceId").Total - by_line).abs().max() < 1e-9


def test_kpis(res, raw):
    k = res["01_kpis"].iloc[0]
    assert k.orders == len(raw["inv"]) and k.customers == raw["inv"].CustomerId.nunique()
    assert k.revenue == pytest.approx(raw["inv"].Total.sum(), abs=0.01)


def test_yearly_growth_matches_pandas(res, raw):
    y = raw["inv"].assign(year=raw["inv"].InvoiceDate.str[:4]).groupby("year").Total.sum()
    growth = (y.pct_change() * 100).round(1)
    got = res["02_yearly_growth"].set_index("year")
    assert got.revenue.tolist() == pytest.approx(y.round(2).tolist())
    assert got.yoy_growth_pct.iloc[1:].tolist() == pytest.approx(growth.iloc[1:].tolist(), abs=0.05)


def test_running_total_and_moving_average(res, raw):
    m = res["03_monthly_trend"]
    assert m.running_total.iloc[-1] == pytest.approx(raw["inv"].Total.sum(), abs=0.01)
    assert m.moving_avg_3m.tolist() == pytest.approx(m.revenue.rolling(3, min_periods=1).mean().round(2).tolist(), abs=0.01)


def test_country_shares_sum_to_100(res):
    c = res["04_country_pareto"]
    assert c.share_pct.sum() == pytest.approx(100, abs=0.5)
    assert c.cumulative_pct.iloc[-1] == 100.0
    assert c.revenue.is_monotonic_decreasing


def test_genre_revenue_reconciles(res, raw):
    g = res["07_genres"]
    assert g.revenue.sum() == pytest.approx(raw["inv"].Total.sum(), abs=0.05)
    top = raw["lines"].assign(v=lambda d: d.UnitPrice * d.Quantity).groupby("genre").v.sum().idxmax()
    assert g.genre.iloc[0] == top


def test_agents_cover_every_customer(res, raw):
    a = res["06_sales_reps"]
    assert a.customers.sum() == len(raw["cust"])
    assert a.revenue.sum() == pytest.approx(raw["inv"].Total.sum(), abs=0.01)


def test_one_top_genre_per_country(res, raw):
    t = res["08_top_genre_per_country"]
    assert t.country.is_unique and len(t) == raw["cust"].Country.nunique()


def test_cohorts_cover_all_customers_and_unobserved_years_are_null(res, raw):
    c = res["10_cohort_retention"]
    assert c.cohort_size.sum() == raw["inv"].CustomerId.nunique()
    last = int(raw["inv"].InvoiceDate.str[:4].max())
    for _, row in c.iterrows():
        for n in range(1, 5):
            assert pd.isna(row[f"year_{n}_pct"]) == (int(row.cohort) + n > last)


def test_rfm_segments_cover_everyone(res, raw):
    r = res["11_rfm_segments"]
    assert r.customers.sum() == raw["inv"].CustomerId.nunique()
    assert r.revenue_share_pct.sum() == pytest.approx(100, abs=0.5)


def test_purchase_gaps_match_pandas(res, raw):
    inv = raw["inv"].assign(d=pd.to_datetime(raw["inv"].InvoiceDate)).sort_values(["CustomerId", "d"])
    gaps = inv.groupby("CustomerId").d.diff().dt.days.dropna()
    g = res["12_purchase_gaps"].iloc[0]
    assert g.repeat_orders == len(gaps) and g.avg_gap_days == pytest.approx(gaps.mean(), abs=0.05)


def test_unsold_tracks_match_anti_join(res, conn):
    total_unsold = conn.execute(
        "SELECT COUNT(*) FROM Track WHERE TrackId NOT IN (SELECT TrackId FROM InvoiceLine)").fetchone()[0]
    assert res["14_unsold_catalog"].never_sold.sum() == total_unsold
