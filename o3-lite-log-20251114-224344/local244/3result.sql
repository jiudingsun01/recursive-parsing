WITH track_durations AS (
    SELECT
        "Track"."TrackId",
        ("Track"."Milliseconds" / 60000.0) AS "Minutes"      -- convert to minutes
    FROM "Track"
),
categorized AS (
    SELECT
        td."TrackId",
        CASE
            WHEN td."Minutes" < 3        THEN 'Short'
            WHEN td."Minutes" <= 5       THEN 'Medium'
            ELSE                             'Long'
        END AS "Category",
        td."Minutes"
    FROM track_durations td
),
track_revenue AS (
    SELECT
        "InvoiceLine"."TrackId",
        SUM("InvoiceLine"."UnitPrice" * "InvoiceLine"."Quantity") AS "Revenue"
    FROM "InvoiceLine"
    GROUP BY "InvoiceLine"."TrackId"
)
SELECT
    c."Category",
    ROUND(MIN(c."Minutes"), 4)  AS "Min_Time_Minutes",
    ROUND(MAX(c."Minutes"), 4)  AS "Max_Time_Minutes",
    ROUND(COALESCE(SUM(tr."Revenue"), 0), 4) AS "Total_Revenue"
FROM categorized c
LEFT JOIN track_revenue tr ON c."TrackId" = tr."TrackId"
GROUP BY c."Category";