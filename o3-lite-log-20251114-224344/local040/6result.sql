WITH joined AS (
    SELECT
        t.boroname,
        t.zipcode,
        it."Estimate_Median_income"  AS median_income,
        it."Estimate_Mean_income"    AS mean_income
    FROM
        trees t
        JOIN income_trees it
          ON t.zipcode = it.zipcode
    WHERE
        t.boroname IS NOT NULL
        AND it."Estimate_Median_income" > 0
        AND it."Estimate_Mean_income"  > 0
)
SELECT
    boroname,
    COUNT(*)                          AS tree_count,
    ROUND(AVG(mean_income), 4)        AS avg_mean_income
FROM
    joined
GROUP BY
    boroname
ORDER BY
    tree_count DESC
LIMIT 3;