-- Q5. Who are the most valuable customers? Lifetime value, orders and rank within their country.
WITH clv AS (
    SELECT c.CustomerId,
           c.FirstName || ' ' || c.LastName AS customer,
           c.Country                         AS country,
           COUNT(i.InvoiceId)                AS orders,
           SUM(i.Total)                      AS lifetime_value,
           MAX(DATE(i.InvoiceDate))          AS last_order
    FROM Customer AS c
    JOIN Invoice AS i ON i.CustomerId = c.CustomerId
    GROUP BY c.CustomerId
)
SELECT customer,
       country,
       orders,
       ROUND(lifetime_value, 2)                                              AS lifetime_value,
       ROUND(100.0 * lifetime_value / SUM(lifetime_value) OVER (), 2)        AS share_pct,
       DENSE_RANK() OVER (ORDER BY lifetime_value DESC)                      AS overall_rank,
       RANK() OVER (PARTITION BY country ORDER BY lifetime_value DESC)       AS rank_in_country,
       last_order
FROM clv
ORDER BY lifetime_value DESC, customer
LIMIT 10;
