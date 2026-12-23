-- Q8. Does taste differ by market? The best-selling genre in each country (ROW_NUMBER per partition).
WITH genre_country AS (
    SELECT c.Country AS country, g.Name AS genre, SUM(il.Quantity) AS units
    FROM InvoiceLine AS il
    JOIN Invoice  AS i ON i.InvoiceId = il.InvoiceId
    JOIN Customer AS c ON c.CustomerId = i.CustomerId
    JOIN Track    AS t ON t.TrackId = il.TrackId
    JOIN Genre    AS g ON g.GenreId = t.GenreId
    GROUP BY c.Country, g.Name
), ranked AS (
    SELECT country, genre, units,
           ROUND(100.0 * units / SUM(units) OVER (PARTITION BY country), 1)       AS share_of_country_pct,
           ROW_NUMBER() OVER (PARTITION BY country ORDER BY units DESC, genre)   AS rn
    FROM genre_country
)
SELECT country, genre AS top_genre, units, share_of_country_pct
FROM ranked
WHERE rn = 1
ORDER BY units DESC, country;
