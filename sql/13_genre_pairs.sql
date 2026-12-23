-- Q13. What is bought together? Genre pairs that appear on the same order (self-join on invoice).
WITH invoice_genre AS (
    SELECT DISTINCT il.InvoiceId, g.Name AS genre
    FROM InvoiceLine AS il
    JOIN Track AS t ON t.TrackId = il.TrackId
    JOIN Genre AS g ON g.GenreId = t.GenreId
), totals AS (
    SELECT genre, COUNT(*) AS orders FROM invoice_genre GROUP BY genre
)
SELECT a.genre AS genre_a, b.genre AS genre_b,
       COUNT(*)                                    AS orders_together,
       ROUND(100.0 * COUNT(*) / ta.orders, 1)      AS pct_of_genre_a_orders
FROM invoice_genre AS a
JOIN invoice_genre AS b ON b.InvoiceId = a.InvoiceId AND a.genre < b.genre
JOIN totals AS ta ON ta.genre = a.genre
GROUP BY a.genre, b.genre
HAVING COUNT(*) >= 10
ORDER BY orders_together DESC, genre_a, genre_b
LIMIT 10;
