# SQL Sales Case Study: a digital music store

**Live demo:** https://elkhoms-sql-case-study.pages.dev — run and edit every query in your browser (SQLite on WebAssembly, no server).

Fourteen business questions about a digital music store, each answered with one SQL query: CTEs, window functions (`LAG`, `RANK`, `DENSE_RANK`, `ROW_NUMBER`, `NTILE`, running totals and moving averages), conditional aggregation, self-joins and anti-joins. Every number in this README is produced by the queries in [`sql/`](sql) and checked by tests against an independent pandas calculation.

![Monthly revenue](docs/images/monthly_revenue.png)

> **About the data.** The [Chinook database](https://github.com/lerocha/chinook-database) (MIT license, © Luis Rocha) is a well-known **sample database** modelled on a digital music store: 59 customers in 24 countries, 412 orders, 3,503 tracks, January 2021 to December 2025. Its catalogue (artists, albums, tracks) comes from a real iTunes library, but **customers and orders are generated**, with very regular patterns (every customer has 6 or 7 orders, most months bring exactly $37.62). The findings below describe this sample, not a real business. The point of the project is the SQL and the way each question is turned into an answer.

## Questions and answers

| # | Business question | Answer from the data | SQL techniques |
|---|---|---|---|
| 1 | How big is the business? | 412 orders from 59 customers, **$2,328.60** revenue, $5.65 per order | aggregates, scalar subquery |
| 2 | Is revenue growing? | **No.** Flat at $449-$481 a year; 2025 is 5.6% below 2024 | CTE, `LAG`, named `WINDOW` |
| 3 | How does revenue move month to month? | Most months are exactly $37.62; a few spikes ($52.62 in Jan 2022) | moving average `ROWS BETWEEN 2 PRECEDING`, running total |
| 4 | Where does revenue come from? | **USA, Canada, France and Brazil bring 52.1%**; USA alone 22.5% | Pareto with `SUM() OVER (ORDER BY ...)`, `RANK` |
| 5 | Who are the most valuable customers? | Helena Holý (Czech Republic), $49.62; the top 10 are within $7 of each other | `DENSE_RANK`, `RANK() OVER (PARTITION BY country)` |
| 6 | How do the sales agents compare? | Jane Peacock leads with 35.8% of revenue, from the most customers (21); revenue per customer is nearly equal | window over an aggregate `SUM(SUM(x)) OVER ()` |
| 7 | What sells? | **Rock is 35.5% of revenue**, then Latin 16.4%, Metal 11.2% | share of total |
| 8 | Does taste differ by market? | Rock is the top genre in 22 of 24 countries (Latin in Sweden, Alternative & Punk in Argentina) | `ROW_NUMBER() OVER (PARTITION BY country)` top-1 per group |
| 9 | Which artists earn the most? | Iron Maiden ($138.60), U2, Metallica, Led Zeppelin; TV series *Lost* is 5th | three CTEs, best item per group |
| 10 | Do customers come back? | 72-80% of the 2021 cohort buy again in each later year | cohort table with conditional `COUNT(DISTINCT CASE ...)`, unobservable years left `NULL` |
| 11 | Which customers need attention? | 14 high-value customers have not bought for about 11 months: 24.9% of revenue at risk | RFM scoring with `NTILE(4)`, `CASE` segments |
| 12 | How often do customers buy? | Every 235 days on average; never within 30 days | `LAG` per customer, `JULIANDAY` |
| 13 | What is bought together? | 58% of Alternative & Punk orders also contain Rock | self-join on order, `HAVING` |
| 14 | How much of the catalogue never sells? | **43% of tracks have never been sold** | anti-join with `LEFT JOIN ... IS NULL` |

Run them yourself: the [live SQL playground](https://elkhoms-sql-case-study.pages.dev) loads the same database and queries (`python scripts/build_web.py` builds it into `site/` for any static host).

Full result tables: [`results/results.md`](results/results.md) (and one CSV per query in [`results/`](results)).

![Revenue by country](docs/images/country_pareto.png)

![Revenue by genre](docs/images/genre_share.png)

## Recommendations (for this sample store)

1. **Win back the "at risk, high value" group (Q11).** 14 customers who used to spend the most have not bought for about 11 months. A targeted offer to them protects a quarter of revenue.
2. **Grow outside the four big markets (Q4).** 20 countries have only 1-2 customers each. Revenue per customer there ($37.62-$46.62) is about the same as in the USA ($40.24), so the gap is reach, not spend.
3. **Promote the catalogue that never sells (Q14).** Almost half of the tracks have no sale. Recommendations built on the genre pairs in Q13 ("people who buy Alternative & Punk also buy Rock") can surface them.
4. **Measure before celebrating a spike (Q3).** Monthly revenue is flat; the few higher months come back to $37.62 within a quarter, so they are not a trend.

## A walk through one query

Q8 finds the best-selling genre in every country. The trick is ranking inside each country and keeping rank 1:

```sql
WITH genre_country AS (           -- units per country and genre
    SELECT c.Country AS country, g.Name AS genre, SUM(il.Quantity) AS units
    FROM InvoiceLine il
    JOIN Invoice  i ON i.InvoiceId = il.InvoiceId
    JOIN Customer c ON c.CustomerId = i.CustomerId
    JOIN Track    t ON t.TrackId = il.TrackId
    JOIN Genre    g ON g.GenreId = t.GenreId
    GROUP BY c.Country, g.Name
), ranked AS (                    -- rank genres inside each country
    SELECT country, genre, units,
           ROW_NUMBER() OVER (PARTITION BY country ORDER BY units DESC, genre) AS rn
    FROM genre_country
)
SELECT country, genre AS top_genre, units
FROM ranked
WHERE rn = 1;
```

`ROW_NUMBER` (not `RANK`) keeps exactly one genre per country, and the extra `genre` in `ORDER BY` makes ties deterministic.

## Run it

```bash
pip install -r requirements.txt
python run_analysis.py          # runs every query, writes results/*.csv and results/results.md
pytest                          # 14 tests
pip install -r requirements-charts.txt && python scripts/make_charts.py   # optional: README charts
```

The database is opened **read-only**, so the analysis cannot change the data. Each `.sql` file also runs on its own in any SQLite client (DB Browser for SQLite, DBeaver, the `sqlite3` shell).

## How the numbers are checked

[`tests/test_queries.py`](tests/test_queries.py) recomputes the key results with pandas and compares: invoice totals equal the sum of their lines, yearly growth and moving averages match pandas, country and genre shares add up to 100% and to total revenue, every customer lands in exactly one cohort and one RFM segment, purchase gaps match `groupby().diff()`, and the unsold-track count matches a separate `NOT IN` query.

## Project layout

```
sql/                  14 queries, one business question each (the first line is the question)
run_analysis.py       runs them all, saves CSVs and results/results.md
results/              query output
tests/                reconciliation tests
scripts/make_charts.py  README charts from the CSVs
data/chinook.sqlite   the Chinook sample database (MIT, see data/LICENSE-chinook.md)
```

## Skills shown

SQL (SQLite dialect, portable to PostgreSQL with small date-function changes) · CTEs · window functions · cohort and RFM analysis · Pareto analysis · data validation with tests · turning query results into business recommendations.

## License

Code: MIT. Data: Chinook database, MIT license, © 2008-2024 Luis Rocha.
