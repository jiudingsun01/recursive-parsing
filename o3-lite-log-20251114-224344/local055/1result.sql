WITH artist_sales AS (
    SELECT
        ar.ArtistId,
        ar.Name,
        SUM(ii.UnitPrice * ii.Quantity) AS total_sales
    FROM invoice_items AS ii
    JOIN tracks      AS t  ON ii.TrackId  = t.TrackId
    JOIN albums      AS al ON t.AlbumId   = al.AlbumId
    JOIN artists     AS ar ON al.ArtistId = ar.ArtistId
    GROUP BY ar.ArtistId, ar.Name
),
-- artist with highest sales (tie-break by name)
top_artist AS (
    SELECT ArtistId, Name
    FROM artist_sales
    ORDER BY total_sales DESC, Name ASC
    LIMIT 1
),
-- artist with lowest (non-zero) sales (tie-break by name)
bottom_artist AS (
    SELECT ArtistId, Name
    FROM artist_sales
    WHERE total_sales > 0
    ORDER BY total_sales ASC, Name ASC
    LIMIT 1
),
-- spending of every customer on the two selected artists
customer_spend AS (
    SELECT
        inv.CustomerId,
        ar.ArtistId,
        SUM(ii.UnitPrice * ii.Quantity) AS spend
    FROM invoice_items AS ii
    JOIN invoices     AS inv ON ii.InvoiceId = inv.InvoiceId
    JOIN tracks       AS t   ON ii.TrackId  = t.TrackId
    JOIN albums       AS al  ON t.AlbumId   = al.AlbumId
    JOIN artists      AS ar  ON al.ArtistId = ar.ArtistId
    WHERE ar.ArtistId IN (SELECT ArtistId FROM top_artist
                          UNION ALL
                          SELECT ArtistId FROM bottom_artist)
    GROUP BY inv.CustomerId, ar.ArtistId
),
avg_spend_top AS (
    SELECT AVG(spend) AS avg_top
    FROM customer_spend
    WHERE ArtistId = (SELECT ArtistId FROM top_artist)
),
avg_spend_bottom AS (
    SELECT AVG(spend) AS avg_bottom
    FROM customer_spend
    WHERE ArtistId = (SELECT ArtistId FROM bottom_artist)
)
SELECT
    ABS(avg_top - avg_bottom) AS avg_difference
FROM avg_spend_top
CROSS JOIN avg_spend_bottom;