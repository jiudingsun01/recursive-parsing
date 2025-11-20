WITH ArtistRevenue AS (
    SELECT ar."ArtistId",
           ar."Name",
           SUM(ii."UnitPrice" * ii."Quantity") AS revenue
    FROM "invoice_items"  ii
    JOIN "tracks"   t  ON t."TrackId"  = ii."TrackId"
    JOIN "albums"   al ON al."AlbumId" = t."AlbumId"
    JOIN "artists"  ar ON ar."ArtistId"= al."ArtistId"
    GROUP BY ar."ArtistId", ar."Name"
),
TopArtist AS (
    SELECT "ArtistId"
    FROM ArtistRevenue
    ORDER BY revenue DESC, "Name" ASC
    LIMIT 1
),
BottomArtist AS (
    SELECT "ArtistId"
    FROM ArtistRevenue
    ORDER BY revenue ASC, "Name" ASC
    LIMIT 1
),
CustomerSpending AS (
    SELECT i."CustomerId",
           ar."ArtistId",
           SUM(ii."UnitPrice" * ii."Quantity") AS spending
    FROM "invoice_items" ii
    JOIN "invoices" i   ON i."InvoiceId" = ii."InvoiceId"
    JOIN "tracks"   t   ON t."TrackId"    = ii."TrackId"
    JOIN "albums"   al  ON al."AlbumId"   = t."AlbumId"
    JOIN "artists"  ar  ON ar."ArtistId"  = al."ArtistId"
    WHERE ar."ArtistId" IN (SELECT "ArtistId" FROM TopArtist
                            UNION
                            SELECT "ArtistId" FROM BottomArtist)
    GROUP BY i."CustomerId", ar."ArtistId"
),
TopAvg AS (
    SELECT AVG(spending) AS avg_top
    FROM CustomerSpending
    WHERE "ArtistId" = (SELECT "ArtistId" FROM TopArtist)
),
BottomAvg AS (
    SELECT AVG(spending) AS avg_bottom
    FROM CustomerSpending
    WHERE "ArtistId" = (SELECT "ArtistId" FROM BottomArtist)
)
SELECT ROUND(ABS((SELECT avg_top FROM TopAvg) - (SELECT avg_bottom FROM BottomAvg)),4) 
       AS average_difference;