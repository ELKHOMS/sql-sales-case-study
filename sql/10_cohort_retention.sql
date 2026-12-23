-- Q10. Do customers come back? Cohorts by first-purchase year: share still buying in later years.
-- A year that lies after the last year in the data is shown as NULL, not 0, because it cannot be observed yet.
WITH first_order AS (
    SELECT CustomerId, CAST(MIN(STRFTIME('%Y', InvoiceDate)) AS INTEGER) AS cohort
    FROM Invoice GROUP BY CustomerId
), activity AS (
    SELECT DISTINCT i.CustomerId, f.cohort,
           CAST(STRFTIME('%Y', i.InvoiceDate) AS INTEGER) - f.cohort AS years_since_first
    FROM Invoice AS i JOIN first_order AS f ON f.CustomerId = i.CustomerId
), last_year AS (
    SELECT CAST(MAX(STRFTIME('%Y', InvoiceDate)) AS INTEGER) AS y FROM Invoice
)
SELECT cohort,
       COUNT(DISTINCT CustomerId) AS cohort_size,
       CASE WHEN cohort + 1 <= (SELECT y FROM last_year) THEN ROUND(100.0 * COUNT(DISTINCT CASE WHEN years_since_first = 1 THEN CustomerId END) / COUNT(DISTINCT CustomerId), 1) END AS year_1_pct,
       CASE WHEN cohort + 2 <= (SELECT y FROM last_year) THEN ROUND(100.0 * COUNT(DISTINCT CASE WHEN years_since_first = 2 THEN CustomerId END) / COUNT(DISTINCT CustomerId), 1) END AS year_2_pct,
       CASE WHEN cohort + 3 <= (SELECT y FROM last_year) THEN ROUND(100.0 * COUNT(DISTINCT CASE WHEN years_since_first = 3 THEN CustomerId END) / COUNT(DISTINCT CustomerId), 1) END AS year_3_pct,
       CASE WHEN cohort + 4 <= (SELECT y FROM last_year) THEN ROUND(100.0 * COUNT(DISTINCT CASE WHEN years_since_first = 4 THEN CustomerId END) / COUNT(DISTINCT CustomerId), 1) END AS year_4_pct
FROM activity
GROUP BY cohort
ORDER BY cohort;
