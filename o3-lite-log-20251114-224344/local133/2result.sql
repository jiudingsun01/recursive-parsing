WITH StyleScores AS (
    /* 1.  Calculate the weighted score for every style that appears in Musical_Preferences */
    SELECT
        mp.StyleID,
        SUM(
            CASE mp.PreferenceSeq
                 WHEN 1 THEN 3   -- first choice
                 WHEN 2 THEN 2   -- second choice
                 WHEN 3 THEN 1   -- third choice
                 ELSE 0
            END
        ) AS total_score
    FROM Musical_Preferences AS mp
    GROUP BY mp.StyleID
),
AvgScore AS (
    /* 2.  Compute the average of those total weighted scores */
    SELECT AVG(total_score) AS avg_score
    FROM StyleScores
)
SELECT
    ms.StyleID,
    ms.StyleName,
    ss.total_score,
    ABS(ss.total_score - a.avg_score) AS score_difference
FROM StyleScores        AS ss
JOIN Musical_Styles     AS ms ON ms.StyleID = ss.StyleID
CROSS JOIN AvgScore     AS a
ORDER BY ms.StyleID;