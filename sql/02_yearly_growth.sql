-- Q2. Is revenue growing? Yearly revenue, orders and year-over-year change (LAG).
WITH yearly AS (
    SELECT STRFTIME('%Y', InvoiceDate) AS year,
           COUNT(*)                    AS orders,
           SUM(Total)                  AS revenue
    FROM Invoice
    GROUP BY year
)
SELECT year,
       orders,
       ROUND(revenue, 2)                                                      AS revenue,
       ROUND(revenue / orders, 2)                                             AS avg_order_value,
       ROUND(100.0 * (revenue - LAG(revenue) OVER w) / LAG(revenue) OVER w, 1) AS yoy_growth_pct
FROM yearly
WINDOW w AS (ORDER BY year)
ORDER BY year;
