-- Q7. What sells? Revenue and units by genre, with share of the total.
SELECT g.Name                                                   AS genre,
       SUM(il.Quantity)                                         AS units,
       ROUND(SUM(il.UnitPrice * il.Quantity), 2)                AS revenue,
       ROUND(100.0 * SUM(il.UnitPrice * il.Quantity)
             / SUM(SUM(il.UnitPrice * il.Quantity)) OVER (), 1) AS share_pct,
       COUNT(DISTINCT il.InvoiceId)                             AS orders_with_genre
FROM InvoiceLine AS il
JOIN Track AS t ON t.TrackId = il.TrackId
JOIN Genre AS g ON g.GenreId = t.GenreId
GROUP BY g.GenreId
ORDER BY revenue DESC, genre;
