-- Q11. Which customers need attention? RFM scores with NTILE, then simple segments.
WITH base AS (
    SELECT c.CustomerId,
           c.FirstName || ' ' || c.LastName                                              AS customer,
           JULIANDAY((SELECT MAX(InvoiceDate) FROM Invoice)) - JULIANDAY(MAX(i.InvoiceDate)) AS recency_days,
           COUNT(i.InvoiceId)                                                            AS frequency,
           SUM(i.Total)                                                                  AS monetary
    FROM Customer AS c JOIN Invoice AS i ON i.CustomerId = c.CustomerId
    GROUP BY c.CustomerId
), scored AS (
    SELECT *,
           NTILE(4) OVER (ORDER BY recency_days DESC) AS r,  -- 4 = bought most recently
           NTILE(4) OVER (ORDER BY frequency)         AS f,
           NTILE(4) OVER (ORDER BY monetary)          AS m
    FROM base
), segmented AS (
    SELECT *,
           CASE
               WHEN r >= 3 AND m >= 3 THEN 'Champions'
               WHEN r >= 3            THEN 'Active, lower spend'
               WHEN m >= 3            THEN 'At risk, high value'
               ELSE                        'Lapsing, low value'
           END AS segment
    FROM scored
)
SELECT segment,
       COUNT(*)                       AS customers,
       ROUND(AVG(recency_days), 0)    AS avg_days_since_last_order,
       ROUND(AVG(frequency), 1)       AS avg_orders,
       ROUND(SUM(monetary), 2)        AS revenue,
       ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS revenue_share_pct
FROM segmented
GROUP BY segment
ORDER BY revenue DESC;
