-- Q12. How often do customers buy? Days between consecutive orders (LAG per customer).
WITH ordered AS (
    SELECT CustomerId, InvoiceDate,
           JULIANDAY(InvoiceDate) - JULIANDAY(LAG(InvoiceDate) OVER (PARTITION BY CustomerId ORDER BY InvoiceDate)) AS gap_days
    FROM Invoice
)
SELECT COUNT(gap_days)               AS repeat_orders,
       ROUND(AVG(gap_days), 1)       AS avg_gap_days,
       MIN(gap_days)                 AS min_gap_days,
       MAX(gap_days)                 AS max_gap_days,
       ROUND(100.0 * SUM(gap_days <= 30) / COUNT(gap_days), 1)  AS within_30_days_pct,
       ROUND(100.0 * SUM(gap_days > 180) / COUNT(gap_days), 1)  AS over_180_days_pct
FROM ordered;
