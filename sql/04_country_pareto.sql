-- Q4. Where does revenue come from? Revenue by country with share and cumulative share (Pareto).
WITH by_country AS (
    SELECT c.Country AS country,
           COUNT(DISTINCT c.CustomerId) AS customers,
           SUM(i.Total)                 AS revenue
    FROM Invoice AS i
    JOIN Customer AS c ON c.CustomerId = i.CustomerId
    GROUP BY c.Country
)
SELECT country,
       customers,
       ROUND(revenue, 2)                                                           AS revenue,
       ROUND(revenue / customers, 2)                                               AS revenue_per_customer,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 1)                            AS share_pct,
       ROUND(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC, country) / SUM(revenue) OVER (), 1) AS cumulative_pct,
       RANK() OVER (ORDER BY revenue DESC)                                         AS revenue_rank
FROM by_country
ORDER BY revenue DESC, country;
