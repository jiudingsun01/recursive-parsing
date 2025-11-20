WITH combined AS (
    SELECT
        t.boroname,
        i.Estimate_Mean_income
    FROM trees AS t
    JOIN income_trees AS i
        ON t.zipcode = i.zipcode
    WHERE 
        i.Estimate_Median_income > 0
        AND i.Estimate_Mean_income  > 0
        AND t.boroname IS NOT NULL
)
SELECT
    boroname           AS borough,
    COUNT(*)           AS tree_count,
    ROUND(AVG(Estimate_Mean_income), 4) AS avg_mean_income
FROM combined
GROUP BY boroname
ORDER BY tree_count DESC
LIMIT 3;