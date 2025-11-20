WITH monthly_category AS (
    /* Total liters sold per category each month (from 2022-01 through the last fully completed month) */
    SELECT
        DATE_TRUNC('month', "date")                       AS month,
        "category_name",
        SUM("volume_sold_liters")                         AS vol_liters
    FROM IOWA_LIQUOR_SALES.IOWA_LIQUOR_SALES.SALES
    WHERE "date" >= '2022-01-01'
      AND "date" < DATE_TRUNC('month', CURRENT_DATE())   -- ensures only complete months
    GROUP BY 1, 2
),
monthly_totals AS (
    /* Total liters sold each month (all categories combined) */
    SELECT
        month,
        SUM(vol_liters) AS total_vol
    FROM monthly_category
    GROUP BY 1
),
monthly_pct AS (
    /* Percentage of month’s total volume contributed by each category */
    SELECT
        mc.month,
        mc."category_name",
        mc.vol_liters / mt.total_vol AS pct_of_month
    FROM monthly_category mc
    JOIN monthly_totals mt
      ON mc.month = mt.month
),
eligible_categories AS (
    /* Categories that (a) appear in at least 24 months and (b) average ≥1 % of monthly volume */
    SELECT
        "category_name"
    FROM monthly_pct
    GROUP BY "category_name"
    HAVING COUNT(*) >= 24
       AND AVG(pct_of_month) >= 0.01        -- 1 % threshold
),
filtered_pct AS (
    /* Keep monthly percentages only for eligible categories */
    SELECT mp.*
    FROM monthly_pct mp
    JOIN eligible_categories ec
      ON mp."category_name" = ec."category_name"
),
pairs AS (
    /* Correlation of monthly percentages between every pair of eligible categories */
    SELECT
        fp1."category_name"                             AS cat1,
        fp2."category_name"                             AS cat2,
        CORR(fp1.pct_of_month, fp2.pct_of_month)        AS corr_coef
    FROM filtered_pct fp1
    JOIN filtered_pct fp2
      ON fp1.month = fp2.month
     AND fp1."category_name" < fp2."category_name"      -- avoid duplicates & self-joins
    GROUP BY 1, 2
)
SELECT
    cat1 AS "CATEGORY_NAME_1",
    cat2 AS "CATEGORY_NAME_2"
FROM pairs
ORDER BY corr_coef ASC
LIMIT 1;