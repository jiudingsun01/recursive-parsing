WITH sales_by_artist AS (
    SELECT
        ar."ArtistId",
        ar."Name",
        COALESCE(SUM(ii."UnitPrice" * ii."Quantity"), 0) AS total_sales
    FROM "artists" ar
    LEFT JOIN "albums"  al ON al."ArtistId" = ar."ArtistId"
    LEFT JOIN "tracks"  t  ON t."AlbumId"   = al."AlbumId"
    LEFT JOIN "invoice_items" ii ON ii."TrackId" = t."TrackId"
    GROUP BY ar."ArtistId", ar."Name"
),

top_artist AS (          -- highest sales, tie-break alphabetically
    SELECT "ArtistId", "Name"
    FROM sales_by_artist
    ORDER BY total_sales DESC, "Name" ASC
    LIMIT 1
),

bottom_artist AS (       -- lowest positive sales, tie-break alphabetically
    SELECT "ArtistId", "Name"
    FROM sales_by_artist
    WHERE total_sales > 0
    ORDER BY total_sales ASC, "Name" ASC
    LIMIT 1
),

customer_spending AS (   -- spend per customer on each of the two artists
    SELECT
        c."CustomerId",
        CASE
            WHEN al."ArtistId" = (SELECT "ArtistId" FROM top_artist)    THEN 'top'
            ELSE 'bottom'
        END AS artist_type,
        SUM(ii."UnitPrice" * ii."Quantity") AS spending
    FROM "customers"      c
    JOIN "invoices"       inv ON inv."CustomerId" = c."CustomerId"
    JOIN "invoice_items"  ii  ON ii."InvoiceId"   = inv."InvoiceId"
    JOIN "tracks"         t   ON t."TrackId"      = ii."TrackId"
    JOIN "albums"         al  ON al."AlbumId"     = t."AlbumId"
    WHERE al."ArtistId" IN (SELECT "ArtistId" FROM top_artist
                            UNION
                            SELECT "ArtistId" FROM bottom_artist)
    GROUP BY c."CustomerId", artist_type
),

average_spending AS (    -- average spending among customers who bought each artist
    SELECT
        artist_type,
        AVG(spending) AS avg_spending
    FROM customer_spending
    GROUP BY artist_type
)

SELECT
    ROUND(ABS(
        (SELECT avg_spending FROM average_spending WHERE artist_type = 'top') -
        (SELECT avg_spending FROM average_spending WHERE artist_type = 'bottom')
    ), 4) AS difference;