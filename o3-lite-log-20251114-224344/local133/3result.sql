WITH WeightedScores AS (
    -- 1.  Calculate weighted score for every style that was ranked
    SELECT
        mp.StyleID,
        SUM(
            CASE mp.PreferenceSeq
                WHEN 1 THEN 3     -- first-choice  = 3 points
                WHEN 2 THEN 2     -- second-choice = 2 points
                WHEN 3 THEN 1     -- third-choice  = 1 point
                ELSE 0
            END
        ) AS total_score
    FROM Musical_Preferences AS mp
    GROUP BY mp.StyleID
),
AvgScore AS (
    -- 2.  Average of the total scores (rounded to 4 decimals)
    SELECT ROUND(AVG(total_score), 4) AS avg_score
    FROM   WeightedScores
)
-- 3.  Return each style’s score and its absolute difference from the average
SELECT
    ws.StyleID,
    ms.StyleName,
    ws.total_score,
    a.avg_score,
    ROUND(ABS(ws.total_score - a.avg_score), 4) AS absolute_difference
FROM   WeightedScores AS ws
CROSS  JOIN AvgScore     AS a
LEFT  JOIN Musical_Styles AS ms
       ON ms.StyleID = ws.StyleID
ORDER BY ws.StyleID;