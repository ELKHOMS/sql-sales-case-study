-- Q6. How do the sales support agents compare? Customers, revenue, share and revenue per customer.
SELECT e.FirstName || ' ' || e.LastName                     AS agent,
       DATE(e.HireDate)                                      AS hired,
       COUNT(DISTINCT c.CustomerId)                          AS customers,
       COUNT(i.InvoiceId)                                    AS orders,
       ROUND(SUM(i.Total), 2)                                AS revenue,
       ROUND(SUM(i.Total) / COUNT(DISTINCT c.CustomerId), 2) AS revenue_per_customer,
       ROUND(100.0 * SUM(i.Total) / SUM(SUM(i.Total)) OVER (), 1) AS share_pct,
       RANK() OVER (ORDER BY SUM(i.Total) DESC)              AS revenue_rank
FROM Employee AS e
JOIN Customer AS c ON c.SupportRepId = e.EmployeeId
JOIN Invoice  AS i ON i.CustomerId = c.CustomerId
GROUP BY e.EmployeeId
ORDER BY revenue DESC;
