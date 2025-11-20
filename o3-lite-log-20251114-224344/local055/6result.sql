WITH track_sales AS (
    /* money spent per track, with artist and customer info */
    SELECT
        ar."ArtistId",
        ar."Name"         AS ArtistName,
        i."CustomerId",
        ii."UnitPrice" * ii."Quantity" AS amount
    FROM "invoice_items"  AS ii
    JOIN "invoices"       AS i   ON i."InvoiceId" = ii."InvoiceId"
    JOIN "tracks"         AS t   ON t."TrackId"   = ii."TrackId"
    JOIN "albums"         AS al  ON al."AlbumId"  = t."AlbumId"
    JOIN "artists"        AS ar  ON ar."ArtistId" = al."ArtistId"
), 
artist_total AS (
    /* total sales per artist */
    SELECT
        ArtistId,
        ArtistName,
        SUM(amount) AS total_sales
    FROM track_sales
    GROUP BY ArtistId, ArtistName
),
top_artist AS (
    /* highest-selling artist (tie broken alphabetically) */
    SELECT ArtistId, ArtistName, total_sales
    FROM artist_total
    ORDER BY total_sales DESC, ArtistName ASC
    LIMIT 1
),
bottom_artist AS (
    /* lowest-selling artist (tie broken alphabetically) */
    SELECT ArtistId, ArtistName, total_sales
    FROM artist_total
    ORDER BY total_sales ASC, ArtistName ASC
    LIMIT 1
),
customer_top AS (
    /* spending per customer on the top-selling artist */
    SELECT
        ts.CustomerId,
        SUM(ts.amount) AS spent_top
    FROM track_sales ts
    JOIN top_artist ta ON ta.ArtistId = ts.ArtistId
    GROUP BY ts.CustomerId
),
customer_bottom AS (
    /* spending per customer on the lowest-selling artist */
    SELECT
        ts.CustomerId,
        SUM(ts.amount) AS spent_bottom
    FROM track_sales ts
    JOIN bottom_artist ba ON ba.ArtistId = ts.ArtistId
    GROUP BY ts.CustomerId
),
avg_top AS (
    SELECT AVG(spent_top) AS avg_top_spent
    FROM customer_top
),
avg_bottom AS (
    SELECT AVG(spent_bottom) AS avg_bottom_spent
    FROM customer_bottom
)
SELECT
    ROUND(ABS(at.avg_top_spent - ab.avg_bottom_spent), 4) AS difference
FROM avg_top at, avg_bottom ab;