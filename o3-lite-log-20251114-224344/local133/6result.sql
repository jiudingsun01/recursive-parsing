WITH style_scores AS (
    /* 1.  Calculate the weighted score for every style */
    SELECT 
        "StyleID",
        SUM(
            CASE "PreferenceSeq"
                 WHEN 1 THEN 3      -- first-choice = 3 points
                 WHEN 2 THEN 2      -- second-choice = 2 points
                 WHEN 3 THEN 1      -- third-choice  = 1 point
                 ELSE 0             -- any other rank gets no points
            END
        ) AS "TotalWeightedScore"
    FROM "Musical_Preferences"
    GROUP BY "StyleID"
),
avg_score AS (
    /* 2.  Compute the average of those style scores */
    SELECT AVG("TotalWeightedScore") AS "AvgTotal" 
    FROM style_scores
)
SELECT
    ss."StyleID",
    ms."StyleName",
    ss."TotalWeightedScore",
    /* 3.  Absolute difference from the overall average */
    ABS(ss."TotalWeightedScore" - avg_score."AvgTotal") AS "ScoreDifference"
FROM         style_scores AS ss
LEFT JOIN    "Musical_Styles" AS ms
       ON    ms."StyleID" = ss."StyleID"
CROSS JOIN   avg_score
ORDER BY     ss."StyleID";