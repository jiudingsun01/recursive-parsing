WITH TrackDuration AS (
    /* 1.  Calculate every track’s duration in minutes and assign a length category */
    SELECT
        t."TrackId",
        t."Milliseconds" / 60000.0              AS duration_minutes,
        CASE
            WHEN t."Milliseconds" < 3*60000 THEN 'Short'
            WHEN t."Milliseconds" < 5*60000 THEN 'Medium'
            ELSE                                   'Long'
        END                                       AS category
    FROM "Track" t
),
TrackRevenue AS (
    /* 2.  Gather total revenue for each track (0 if it never sold) */
    SELECT
        td."TrackId",
        td.category,
        td.duration_minutes,
        COALESCE(SUM(il."UnitPrice" * il."Quantity"), 0) AS revenue
    FROM TrackDuration td
    LEFT JOIN "InvoiceLine" il
           ON td."TrackId" = il."TrackId"
    GROUP BY td."TrackId", td.category, td.duration_minutes
)
SELECT
    category,
    ROUND(MIN(duration_minutes), 4)   AS min_time_minutes,
    ROUND(MAX(duration_minutes), 4)   AS max_time_minutes,
    ROUND(SUM(revenue), 4)            AS total_revenue
FROM TrackRevenue
GROUP BY category
ORDER BY category;