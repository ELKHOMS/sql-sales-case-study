-- Q3. How does revenue move month to month? 3-month moving average and running total.
WITH monthly AS (
    SELECT STRFTIME('%Y-%m', InvoiceDate) AS month, SUM(Total) AS revenue
    FROM Invoice
    GROUP BY month
)
SELECT month,
       ROUND(revenue, 2)                                                                  AS revenue,
       ROUND(AVG(revenue) OVER (ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS moving_avg_3m,
       ROUND(SUM(revenue) OVER (ORDER BY month), 2)                                       AS running_total
FROM monthly
ORDER BY month;
