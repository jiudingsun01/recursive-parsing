WITH artist_revenue AS (
    SELECT ar.ArtistId,
           ar.Name,
           COALESCE(SUM(ii.UnitPrice * ii.Quantity), 0) AS revenue
    FROM artists ar
    LEFT JOIN albums  al ON al.ArtistId = ar.ArtistId
    LEFT JOIN tracks  t  ON t.AlbumId     = al.AlbumId
    LEFT JOIN invoice_items ii ON ii.TrackId = t.TrackId
    GROUP BY ar.ArtistId
),
top_artist AS (                       -- highest revenue, tie-break by name
    SELECT ArtistId
    FROM artist_revenue
    ORDER BY revenue DESC, Name ASC
    LIMIT 1
),
low_artist AS (                       -- lowest revenue, tie-break by name
    SELECT ArtistId
    FROM artist_revenue
    ORDER BY revenue ASC, Name ASC
    LIMIT 1
),
customer_spend AS (                   -- spend per customer on each of the 2 artists
    SELECT i.CustomerId,
           ar.ArtistId,
           SUM(ii.UnitPrice * ii.Quantity) AS spend
    FROM invoices i
    JOIN invoice_items ii ON ii.InvoiceId = i.InvoiceId
    JOIN tracks  t  ON t.TrackId  = ii.TrackId
    JOIN albums  al ON al.AlbumId = t.AlbumId
    JOIN artists ar ON ar.ArtistId = al.ArtistId
    WHERE ar.ArtistId IN (SELECT ArtistId FROM top_artist
                          UNION ALL
                          SELECT ArtistId FROM low_artist)
    GROUP BY i.CustomerId, ar.ArtistId
),
pivot AS (                            -- turn rows into two spend columns
    SELECT CustomerId,
           SUM(CASE WHEN ArtistId = (SELECT ArtistId FROM top_artist) THEN spend END) AS spend_top,
           SUM(CASE WHEN ArtistId = (SELECT ArtistId FROM low_artist) THEN spend END) AS spend_low
    FROM customer_spend
    GROUP BY CustomerId
),
averages AS (                         -- average spend among buyers of each artist
    SELECT AVG(spend_top) AS avg_top
    FROM pivot
    WHERE spend_top IS NOT NULL
),
averages2 AS (
    SELECT (SELECT avg_top FROM averages) AS avg_top,
           (SELECT AVG(spend_low) FROM pivot WHERE spend_low IS NOT NULL) AS avg_low
)
SELECT ROUND(ABS(avg_top - avg_low), 4) AS difference
FROM averages2;