SELECT
    t.boroname                                   AS borough,
    COUNT(*)                                     AS tree_count,
    ROUND(AVG(i."Estimate_Mean_income"), 4)      AS avg_mean_income
FROM   trees AS t
JOIN   income_trees AS i
       ON t.zipcode = i.zipcode                         -- unify trees with income by ZIP
WHERE  i."Estimate_Median_income" > 0                   -- keep only valid income rows
  AND  i."Estimate_Mean_income"   > 0
  AND  t.boroname IS NOT NULL
  AND  TRIM(t.boroname) <> ''
GROUP BY t.boroname
ORDER BY tree_count DESC                                -- highest number of trees
LIMIT 3;                                                -- top three boroughs