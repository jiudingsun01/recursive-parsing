WITH artist_sales AS (
    /* total revenue per artist */
    SELECT  al."ArtistId",
            SUM(ii."UnitPrice" * ii."Quantity") AS revenue
    FROM    albums        al
    JOIN    tracks        t   ON t."AlbumId"   = al."AlbumId"
    JOIN    invoice_items ii  ON ii."TrackId"  = t."TrackId"
    GROUP BY al."ArtistId"
),
best_artist AS (
    /* artist(s) with the highest revenue */
    SELECT  a."ArtistId"
    FROM    artist_sales a
    WHERE   a.revenue = (SELECT MAX(revenue) FROM artist_sales)
),
customer_spending AS (
    /* spending of each customer on tracks from the best-selling artist */
    SELECT  inv."CustomerId",
            SUM(ii."UnitPrice" * ii."Quantity") AS amount_spent
    FROM            best_artist      ba
    JOIN albums     al  ON al."ArtistId" = ba."ArtistId"
    JOIN tracks     t   ON t."AlbumId"   = al."AlbumId"
    JOIN invoice_items ii ON ii."TrackId" = t."TrackId"
    JOIN invoices   inv ON inv."InvoiceId" = ii."InvoiceId"
    GROUP BY inv."CustomerId"
)
SELECT  c."FirstName",
        ROUND(cs.amount_spent, 4) AS AmountSpent
FROM    customer_spending cs
JOIN    customers c ON c."CustomerId" = cs."CustomerId"
WHERE   cs.amount_spent < 1
ORDER BY c."FirstName";