WITH artist_sales AS (
    SELECT ar.ArtistId,
           SUM(ii.UnitPrice * ii.Quantity) AS total_sales
    FROM invoice_items  AS ii
    JOIN tracks         AS t  ON t.TrackId  = ii.TrackId
    JOIN albums         AS al ON al.AlbumId = t.AlbumId
    JOIN artists        AS ar ON ar.ArtistId = al.ArtistId
    GROUP BY ar.ArtistId
),
best_artist AS (
    SELECT ArtistId
    FROM artist_sales
    ORDER BY total_sales DESC
    LIMIT 1
),
customer_spending AS (
    SELECT c.CustomerId,
           c.FirstName,
           SUM(ii.UnitPrice * ii.Quantity) AS amount_spent
    FROM customers      AS c
    JOIN invoices       AS i  ON i.CustomerId  = c.CustomerId
    JOIN invoice_items  AS ii ON ii.InvoiceId  = i.InvoiceId
    JOIN tracks         AS t  ON t.TrackId     = ii.TrackId
    JOIN albums         AS al ON al.AlbumId    = t.AlbumId
    JOIN best_artist    AS ba ON ba.ArtistId   = al.ArtistId
    GROUP BY c.CustomerId
)
SELECT FirstName,
       ROUND(amount_spent, 4) AS AmountSpent
FROM customer_spending
WHERE amount_spent < 1
ORDER BY FirstName;