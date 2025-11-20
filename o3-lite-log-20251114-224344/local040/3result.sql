WITH merged AS (
    SELECT
        t.boroname,
        i."Estimate_Median_income"  AS median_income,
        i."Estimate_Mean_income"    AS mean_income
    FROM
        trees               AS t
    LEFT JOIN
        income_trees        AS i
          ON t.zipcode = i.zipcode
)
SELECT
    boroname,
    COUNT(*)                             AS tree_count,
    ROUND(AVG(mean_income), 4)           AS average_mean_income
FROM
    merged
WHERE
        boroname IS NOT NULL
    AND boroname <> ''
    AND median_income > 0
    AND mean_income  > 0
GROUP BY
    boroname
ORDER BY
    tree_count DESC
LIMIT 3;