WITH "Weighted" AS (
    SELECT
        "StyleID",
        SUM(
            CASE "PreferenceSeq"
                WHEN 1 THEN 3       -- 1st choice ⇒ 3 points
                WHEN 2 THEN 2       -- 2nd choice ⇒ 2 points
                WHEN 3 THEN 1       -- 3rd choice ⇒ 1 point
                ELSE 0              -- any other ranking (if present)
            END
        ) AS "TotalWeightedScore"
    FROM "Musical_Preferences"
    GROUP BY "StyleID"
),
"AverageScore" AS (
    SELECT AVG("TotalWeightedScore") AS "AvgScore"
    FROM "Weighted"
)
SELECT
    w."StyleID",
    ms."StyleName",
    w."TotalWeightedScore"                          AS "WeightedScore",
    ROUND(ABS(w."TotalWeightedScore" - a."AvgScore"), 4) 
                                                    AS "DifferenceFromAverage"
FROM "Weighted" w
LEFT JOIN "Musical_Styles" ms
       ON ms."StyleID" = w."StyleID"
CROSS JOIN "AverageScore" a
ORDER BY w."StyleID";