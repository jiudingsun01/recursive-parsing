WITH TrackDurations AS (
    SELECT
        "TrackId",
        "Milliseconds",
        "Milliseconds" / 60000.0            AS DurationMinutes,
        CASE
            WHEN "Milliseconds" < 180000 THEN 'Short'      -- < 3 minutes
            WHEN "Milliseconds" < 300000 THEN 'Medium'     -- 3-5 minutes
            ELSE 'Long'                                    -- > 5 minutes
        END AS LengthCategory
    FROM "Track"
),
TrackSales AS (
    SELECT
        "TrackId",
        SUM("UnitPrice" * "Quantity") AS Revenue
    FROM "InvoiceLine"
    GROUP BY "TrackId"
),
TrackInfo AS (
    SELECT
        td.LengthCategory,
        td.DurationMinutes,
        IFNULL(ts.Revenue, 0) AS Revenue
    FROM TrackDurations td
    LEFT JOIN TrackSales ts ON td."TrackId" = ts."TrackId"
)
SELECT
    LengthCategory                            AS Category,
    ROUND(MIN(DurationMinutes), 4)            AS Min_Duration_Minutes,
    ROUND(MAX(DurationMinutes), 4)            AS Max_Duration_Minutes,
    ROUND(SUM(Revenue), 4)                    AS Total_Revenue
FROM TrackInfo
GROUP BY LengthCategory
ORDER BY Category;