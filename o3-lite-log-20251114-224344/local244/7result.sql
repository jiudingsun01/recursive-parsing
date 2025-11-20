WITH TrackDurations AS (
    SELECT
        t."TrackId",
        t."Milliseconds",
        t."Milliseconds" / 60000.0          AS Minutes,
        CASE
            WHEN t."Milliseconds" < 180000 THEN 'Short'        -- < 3 minutes
            WHEN t."Milliseconds" <= 300000 THEN 'Medium'      -- 3–5 minutes
            ELSE 'Long'                                        -- > 5 minutes
        END                                   AS LengthCategory
    FROM "Track" t
)
SELECT
    td.LengthCategory                                    AS Category,
    MIN(td.Minutes)              AS MinTimeMinutes,
    MAX(td.Minutes)              AS MaxTimeMinutes,
    ROUND(SUM(il."UnitPrice" * il."Quantity"), 4) AS TotalRevenue
FROM TrackDurations td
JOIN "InvoiceLine" il
  ON td."TrackId" = il."TrackId"
GROUP BY td.LengthCategory
ORDER BY td.LengthCategory;