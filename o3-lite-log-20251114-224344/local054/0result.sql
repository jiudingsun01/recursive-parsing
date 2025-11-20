WITH artist_sales AS (
    /* total revenue per artist */
    SELECT ar."ArtistId",
           SUM(ii."UnitPrice" * ii."Quantity") AS total_sales
    FROM invoice_items        ii
    JOIN tracks               t  ON t."TrackId"  = ii."TrackId"
    JOIN albums               al ON al."AlbumId" = t."AlbumId"
    JOIN artists              ar ON ar."ArtistId" = al."ArtistId"
    GROUP BY ar."ArtistId"
),
best_artist AS (
    /* the best-selling artist (highest revenue) */
    SELECT "ArtistId"
    FROM artist_sales
    ORDER BY total_sales DESC
    LIMIT 1
),
customer_spending AS (
    /* spending of each customer on that artist’s tracks */
    SELECT c."CustomerId",
           c."FirstName",
           SUM(ii."UnitPrice" * ii."Quantity") AS amount
    FROM best_artist          ba
    JOIN albums               al  ON al."ArtistId" = ba."ArtistId"
    JOIN tracks               t   ON t."AlbumId"  = al."AlbumId"
    JOIN invoice_items        ii  ON ii."TrackId" = t."TrackId"
    JOIN invoices             inv ON inv."InvoiceId" = ii."InvoiceId"
    JOIN customers            c   ON c."CustomerId" = inv."CustomerId"
    GROUP BY c."CustomerId", c."FirstName"
)
SELECT cs."FirstName",
       ROUND(cs.amount, 4) AS amount
FROM customer_spending cs
WHERE cs.amount < 1
ORDER BY cs.amount DESC, cs."FirstName";