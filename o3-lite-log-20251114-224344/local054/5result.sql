WITH artist_sales AS (
    SELECT al."ArtistId",
           SUM(ii."UnitPrice" * ii."Quantity") AS total_sales
    FROM "invoice_items" ii
    JOIN "tracks"        t  ON t."TrackId"  = ii."TrackId"
    JOIN "albums"        al ON al."AlbumId" = t."AlbumId"
    GROUP BY al."ArtistId"
),
best_artist AS (
    SELECT "ArtistId"
    FROM artist_sales
    ORDER BY total_sales DESC
    LIMIT 1
),
customer_spending AS (
    SELECT c."FirstName",
           SUM(ii."UnitPrice" * ii."Quantity") AS amount_spent
    FROM "invoices"       i
    JOIN "invoice_items" ii ON ii."InvoiceId" = i."InvoiceId"
    JOIN "tracks"         t  ON t."TrackId"   = ii."TrackId"
    JOIN "albums"         al ON al."AlbumId"  = t."AlbumId"
    JOIN "customers"      c  ON c."CustomerId"= i."CustomerId"
    WHERE al."ArtistId" = (SELECT "ArtistId" FROM best_artist)
    GROUP BY c."CustomerId", c."FirstName"
)
SELECT "FirstName",
       ROUND(amount_spent, 4) AS AmountSpent
FROM customer_spending
WHERE amount_spent < 1
ORDER BY "FirstName";