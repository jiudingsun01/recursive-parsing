WITH TrackDurations AS (
    /* 1. Work out every track’s length in minutes and put it in a bucket   */
    SELECT
        TrackId,
        Milliseconds / 60000.0                                    AS duration_minutes,
        CASE
            WHEN Milliseconds / 60000.0 < 3 THEN 'Short'
            WHEN Milliseconds / 60000.0 < 5 THEN 'Medium'
            ELSE 'Long'
        END                                                      AS Category
    FROM Track
)

SELECT
    TD.Category                                                  AS Category,
    ROUND( MIN(TD.duration_minutes), 4 )                         AS Min_Time_Minutes,
    ROUND( MAX(TD.duration_minutes), 4 )                         AS Max_Time_Minutes,
    ROUND( SUM( COALESCE(IL.UnitPrice * IL.Quantity, 0) ), 4 )   AS Total_Revenue
FROM           TrackDurations TD
LEFT  JOIN     InvoiceLine   IL  ON TD.TrackId = IL.TrackId
GROUP BY       TD.Category
ORDER BY       CASE TD.Category
                   WHEN 'Short'  THEN 1
                   WHEN 'Medium' THEN 2
                   ELSE 3
               END;