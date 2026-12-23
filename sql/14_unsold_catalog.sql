-- Q14. How much of the catalog never sells? Unsold tracks by media type (anti-join).
SELECT mt.Name                                            AS media_type,
       COUNT(*)                                           AS tracks,
       SUM(il.TrackId IS NULL)                            AS never_sold,
       ROUND(100.0 * SUM(il.TrackId IS NULL) / COUNT(*), 1) AS never_sold_pct
FROM Track AS t
JOIN MediaType AS mt ON mt.MediaTypeId = t.MediaTypeId
LEFT JOIN (SELECT DISTINCT TrackId FROM InvoiceLine) AS il ON il.TrackId = t.TrackId
GROUP BY mt.MediaTypeId
ORDER BY tracks DESC;
