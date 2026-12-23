-- Q9. Which artists earn the most, and what is each one's best-selling track?
WITH track_sales AS (
    SELECT ar.ArtistId, ar.Name AS artist, t.Name AS track,
           SUM(il.UnitPrice * il.Quantity) AS revenue, SUM(il.Quantity) AS units
    FROM InvoiceLine AS il
    JOIN Track  AS t  ON t.TrackId = il.TrackId
    JOIN Album  AS al ON al.AlbumId = t.AlbumId
    JOIN Artist AS ar ON ar.ArtistId = al.ArtistId
    GROUP BY ar.ArtistId, t.TrackId
), artist_totals AS (
    SELECT ArtistId, artist, SUM(revenue) AS revenue, SUM(units) AS units,
           COUNT(*) AS tracks_sold
    FROM track_sales GROUP BY ArtistId
), best_track AS (
    SELECT ArtistId, track,
           ROW_NUMBER() OVER (PARTITION BY ArtistId ORDER BY units DESC, track) AS rn
    FROM track_sales
)
SELECT DENSE_RANK() OVER (ORDER BY a.revenue DESC) AS rank,
       a.artist, a.units, ROUND(a.revenue, 2) AS revenue, a.tracks_sold, b.track AS best_selling_track
FROM artist_totals AS a
JOIN best_track AS b ON b.ArtistId = a.ArtistId AND b.rn = 1
ORDER BY a.revenue DESC, a.artist
LIMIT 10;
