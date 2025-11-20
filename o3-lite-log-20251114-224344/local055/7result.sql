WITH artist_sales AS (
    /* total revenue per artist */
    SELECT  ar.ArtistId,
            ar.Name AS ArtistName,
            SUM(ii.UnitPrice * ii.Quantity) AS TotalSales
    FROM    artists        ar
    JOIN    albums         al ON al.ArtistId = ar.ArtistId
    JOIN    tracks         t  ON t.AlbumId   = al.AlbumId
    JOIN    invoice_items  ii ON ii.TrackId  = t.TrackId
    GROUP BY ar.ArtistId,
             ar.Name
),
selected_artists AS (
    /* highest- and lowest-selling artists (ties -> alphabetical) */
    SELECT ArtistId, ArtistName, 'top' AS role
    FROM (
        SELECT ArtistId, ArtistName
        FROM   artist_sales
        ORDER  BY TotalSales DESC, ArtistName ASC
        LIMIT 1
    )

    UNION ALL

    SELECT ArtistId, ArtistName, 'bottom' AS role
    FROM (
        SELECT ArtistId, ArtistName
        FROM   artist_sales
        ORDER  BY TotalSales ASC, ArtistName ASC
        LIMIT 1
    )
),
customer_artist_spending AS (
    /* spending per customer on the selected artists */
    SELECT  sa.role,
            inv.CustomerId,
            SUM(ii.UnitPrice * ii.Quantity) AS CustomerArtistSpent
    FROM    selected_artists sa
    JOIN    albums         al  ON al.ArtistId = sa.ArtistId
    JOIN    tracks         t   ON t.AlbumId   = al.AlbumId
    JOIN    invoice_items  ii  ON ii.TrackId  = t.TrackId
    JOIN    invoices       inv ON inv.InvoiceId = ii.InvoiceId
    GROUP BY sa.role,
             inv.CustomerId
),
avg_spending AS (
    /* average spending for customers who bought from each artist */
    SELECT  role,
            AVG(CustomerArtistSpent) AS avg_spent
    FROM    customer_artist_spending
    GROUP BY role
)
SELECT ROUND(
         ABS(
             (SELECT avg_spent FROM avg_spending WHERE role = 'top')
           - (SELECT avg_spent FROM avg_spending WHERE role = 'bottom')
         ), 4
       ) AS avg_spending_difference;