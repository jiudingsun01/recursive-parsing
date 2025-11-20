WITH artist_sales AS (
    /* total revenue per artist (include artists with no sales) */
    SELECT ar.ArtistId,
           ar.Name,
           COALESCE(SUM(ii.UnitPrice * ii.Quantity),0) AS total_sales
    FROM artists           ar
    LEFT JOIN albums       al ON al.ArtistId = ar.ArtistId
    LEFT JOIN tracks       t  ON t.AlbumId   = al.AlbumId
    LEFT JOIN invoice_items ii ON ii.TrackId  = t.TrackId
    GROUP BY ar.ArtistId, ar.Name
),
top_artist AS (          /* best-selling artist, tie ‑> alphabetical */
    SELECT ArtistId, Name
    FROM   artist_sales
    ORDER BY total_sales DESC, Name ASC
    LIMIT 1
),
bottom_artist AS (       /* worst-selling artist, tie ‑> alphabetical */
    SELECT ArtistId, Name
    FROM   artist_sales
    ORDER BY total_sales ASC, Name ASC
    LIMIT 1
),
/* what each customer spent on the top artist */
customer_top AS (
    SELECT c.CustomerId,
           SUM(ii.UnitPrice * ii.Quantity) AS spent_top
    FROM   customers      c
    JOIN   invoices       inv ON inv.CustomerId = c.CustomerId
    JOIN   invoice_items  ii  ON ii.InvoiceId   = inv.InvoiceId
    JOIN   tracks         t   ON t.TrackId      = ii.TrackId
    JOIN   albums         al  ON al.AlbumId     = t.AlbumId
    JOIN   top_artist     ta  ON ta.ArtistId    = al.ArtistId
    GROUP  BY c.CustomerId
),
/* what each customer spent on the bottom artist */
customer_bottom AS (
    SELECT c.CustomerId,
           SUM(ii.UnitPrice * ii.Quantity) AS spent_bottom
    FROM   customers        c
    JOIN   invoices         inv ON inv.CustomerId = c.CustomerId
    JOIN   invoice_items    ii  ON ii.InvoiceId   = inv.InvoiceId
    JOIN   tracks           t   ON t.TrackId      = ii.TrackId
    JOIN   albums           al  ON al.AlbumId     = t.AlbumId
    JOIN   bottom_artist    ba  ON ba.ArtistId    = al.ArtistId
    GROUP  BY c.CustomerId
),
avg_top AS (
    SELECT AVG(spent_top) AS avg_top
    FROM   customer_top            -- only customers who bought top artist
),
avg_bottom AS (
    SELECT AVG(spent_bottom) AS avg_bottom
    FROM   customer_bottom         -- only customers who bought bottom artist
)
SELECT ROUND(ABS(COALESCE(avg_top.avg_top,0) - COALESCE(avg_bottom.avg_bottom,0)), 4) AS difference
FROM   avg_top, avg_bottom;