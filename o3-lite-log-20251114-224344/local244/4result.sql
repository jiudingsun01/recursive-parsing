SELECT
    CASE
        WHEN t."Milliseconds" < 180000                    THEN 'Short'
        WHEN t."Milliseconds" BETWEEN 180000 AND 300000   THEN 'Medium'
        ELSE 'Long'
    END                                                     AS Category,
    ROUND( MIN(t."Milliseconds" / 60000.0), 4 )             AS MinMinutes,
    ROUND( MAX(t."Milliseconds" / 60000.0), 4 )             AS MaxMinutes,
    ROUND( SUM( COALESCE(il."UnitPrice" * il."Quantity", 0) ), 4 ) AS TotalRevenue
FROM "Track"          AS t
LEFT JOIN "InvoiceLine" AS il  ON il."TrackId" = t."TrackId"
GROUP BY Category
ORDER BY Category;