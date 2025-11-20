WITH track_durations AS (
    SELECT
        t."TrackId",
        t."Milliseconds" / 60000.0           AS duration_min,
        CASE
            WHEN t."Milliseconds" / 60000.0 < 3  THEN 'Short'
            WHEN t."Milliseconds" / 60000.0 < 5  THEN 'Medium'
            ELSE                                    'Long'
        END                                   AS category
    FROM "Track" t
),
track_revenue AS (
    SELECT
        il."TrackId",
        SUM(il."UnitPrice" * il."Quantity") AS revenue
    FROM "InvoiceLine" il
    GROUP BY il."TrackId"
)
SELECT
    td.category                                AS Category,
    ROUND(MIN(td.duration_min), 4)             AS MinDurationMinutes,
    ROUND(MAX(td.duration_min), 4)             AS MaxDurationMinutes,
    ROUND(SUM(COALESCE(tr.revenue, 0)), 4)     AS TotalRevenue
FROM track_durations td
LEFT JOIN track_revenue tr USING ("TrackId")
GROUP BY td.category
ORDER BY td.category;