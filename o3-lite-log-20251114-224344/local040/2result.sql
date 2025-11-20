WITH merged AS (
    -- Join each tree to the income figures for its ZIP code
    SELECT
        t.boroname,
        it."Estimate_Mean_income" AS mean_income,
        it."Estimate_Median_income" AS median_income
    FROM trees               AS t
    JOIN income_trees        AS it
         ON t.zipcode = it.zipcode
    WHERE t.boroname IS NOT NULL
      AND it."Estimate_Mean_income"  > 0
      AND it."Estimate_Median_income" > 0
),
by_borough AS (
    -- Aggregate to get tree counts and average mean income per borough
    SELECT
        boroname,
        COUNT(*)                       AS tree_count,
        AVG(mean_income)               AS avg_mean_income
    FROM merged
    GROUP BY boroname
)
-- pick the three boroughs with the most trees and show their average mean income
SELECT
    boroname,
    ROUND(avg_mean_income, 4) AS average_mean_income
FROM by_borough
ORDER BY tree_count DESC
LIMIT 3;