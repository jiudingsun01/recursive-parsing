SELECT
    t.boroname                              AS borough,
    COUNT(*)                                AS tree_count,
    ROUND(AVG(i."Estimate_Mean_income"),4)  AS avg_mean_income
FROM
    trees            AS t
JOIN
    income_trees     AS i
      ON i."zipcode" = t."zipcode"               -- unify by ZIP code
WHERE
      i."Estimate_Median_income" > 0             -- valid median income
  AND i."Estimate_Mean_income"  > 0              -- valid mean income
  AND t."boroname" IS NOT NULL                  -- valid borough name
GROUP BY
    t.boroname
ORDER BY
    tree_count DESC
LIMIT 3;