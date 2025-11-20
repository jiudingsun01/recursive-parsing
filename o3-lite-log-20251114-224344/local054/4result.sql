WITH artist_sales AS (
    SELECT al.ArtistId,
           SUM(ii.UnitPrice * ii.Quantity) AS total_sales
    FROM albums          al
    JOIN tracks          t  ON t.AlbumId   = al.AlbumId
    JOIN invoice_items   ii ON ii.TrackId  = t.TrackId
    GROUP BY al.ArtistId
),
best_selling_artist AS (
    SELECT ArtistId
    FROM artist_sales
    ORDER BY total_sales DESC
    LIMIT 1
),
customer_spend AS (
    SELECT c.FirstName,
           SUM(ii.UnitPrice * ii.Quantity) AS spend
    FROM customers        c
    JOIN invoices         i  ON i.CustomerId = c.CustomerId
    JOIN invoice_items    ii ON ii.InvoiceId = i.InvoiceId
    JOIN tracks           t  ON t.TrackId    = ii.TrackId
    JOIN albums           al ON al.AlbumId   = t.AlbumId
    WHERE al.ArtistId = (SELECT ArtistId FROM best_selling_artist)
    GROUP BY c.CustomerId
)
SELECT FirstName,
       ROUND(spend, 4) AS AmountSpent
FROM customer_spend
WHERE spend < 1
ORDER BY FirstName;