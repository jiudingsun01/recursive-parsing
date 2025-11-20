WITH StyleScores AS (
    /* 1.  Calculate the weighted score for every style that received at least one ranking */
    SELECT
        mp."StyleID",
        SUM( CASE mp."PreferenceSeq"
                 WHEN 1 THEN 3      -- first choice  -> 3 points
                 WHEN 2 THEN 2      -- second choice -> 2 points
                 WHEN 3 THEN 1      -- third choice  -> 1 point
             END
        ) AS TotalScore
    FROM "Musical_Preferences" mp
    WHERE mp."PreferenceSeq" BETWEEN 1 AND 3          -- ignore any unexpected values
    GROUP BY mp."StyleID"
),
AvgScore AS (
    /* 2.  Average total score across all styles that were ranked */
    SELECT ROUND(AVG(TotalScore),4) AS AvgScore
    FROM StyleScores
)
SELECT
    ss."StyleID",
    ms."StyleName",
    ss.TotalScore,
    a.AvgScore,
    ROUND(ABS(ss.TotalScore - a.AvgScore),4) AS AbsDifference
FROM StyleScores ss
JOIN "Musical_Styles" ms ON ms."StyleID" = ss."StyleID"
CROSS JOIN AvgScore a
ORDER BY ss."StyleID";