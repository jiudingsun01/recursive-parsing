WITH artist_sales AS (
    SELECT al."ArtistId",
           SUM(ii."UnitPrice" * ii."Quantity") AS total_sales
    FROM "invoice_items" AS ii
    JOIN "tracks"        AS t  ON t."TrackId"  = ii."TrackId"
    JOIN "albums"        AS al ON al."AlbumId" = t."AlbumId"
    GROUP BY al."ArtistId"
),
best_selling_artist AS (
    SELECT "ArtistId"
    FROM artist_sales
    ORDER BY total_sales DESC
    LIMIT 1
),
customer_spending AS (
    SELECT c."FirstName",
           SUM(ii."UnitPrice" * ii."Quantity") AS amount_spent
    FROM "customers"      AS c
    JOIN "invoices"       AS i  ON i."CustomerId" = c."CustomerId"
    JOIN "invoice_items"  AS ii ON ii."InvoiceId" = i."InvoiceId"
    JOIN "tracks"         AS t  ON t."TrackId"    = ii."TrackId"
    JOIN "albums"         AS al ON al."AlbumId"   = t."AlbumId"
    WHERE al."ArtistId" = (SELECT "ArtistId" FROM best_selling_artist)
    GROUP BY c."CustomerId"
)
SELECT "FirstName",
       amount_spent
FROM customer_spending
WHERE amount_spent < 1;