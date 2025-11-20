WITH style_scores AS (
    /*1.  Calculate the weighted‐score for every style that was ranked at least once*/
    SELECT 
        "StyleID",
        SUM(
            CASE "PreferenceSeq"
                 WHEN 1 THEN 3   /*first choice => 3 points*/
                 WHEN 2 THEN 2   /*second choice => 2 points*/
                 WHEN 3 THEN 1   /*third choice  => 1 point */
                 ELSE 0
            END
        ) AS total_score
    FROM "Musical_Preferences"
    GROUP BY "StyleID"
),
avg_score AS (
    /*2.  Average of the weighted scores across all ranked styles*/
    SELECT AVG(total_score) AS avg_total_score
    FROM style_scores
)
SELECT 
    ss."StyleID",
    ms."StyleName",
    ss.total_score                            AS total_weighted_score,
    a.avg_total_score                         AS average_weighted_score,
    ABS(ss.total_score - a.avg_total_score)   AS difference_from_average
FROM style_scores ss
CROSS JOIN avg_score a
LEFT JOIN "Musical_Styles" ms 
       ON ms."StyleID" = ss."StyleID"
ORDER BY ss.total_score DESC;