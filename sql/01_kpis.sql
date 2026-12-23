-- Q1. How big is the business? Headline KPIs for the whole period.
SELECT
    COUNT(DISTINCT i.InvoiceId)                                   AS orders,
    COUNT(DISTINCT i.CustomerId)                                  AS customers,
    ROUND(SUM(i.Total), 2)                                        AS revenue,
    ROUND(SUM(i.Total) / COUNT(DISTINCT i.InvoiceId), 2)          AS avg_order_value,
    ROUND(1.0 * (SELECT COUNT(*) FROM InvoiceLine) / COUNT(*), 2) AS tracks_per_order,
    MIN(DATE(i.InvoiceDate))                                      AS first_order,
    MAX(DATE(i.InvoiceDate))                                      AS last_order
FROM Invoice AS i;
