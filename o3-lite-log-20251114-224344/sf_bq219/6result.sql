WITH
-- 1. Determine totals for each month (starting Jan-2022 through the last fully-completed month)
"MONTH_TOTALS" AS (
    SELECT
        DATE_TRUNC('month', "date")           AS "month_start",
        SUM("volume_sold_liters")             AS "total_volume_liters"
    FROM IOWA_LIQUOR_SALES.IOWA_LIQUOR_SALES.SALES
    WHERE "date" >= '2022-01-01'
      AND "date" <  DATE_TRUNC('month', CURRENT_DATE)     -- exclude the current (partial) month
    GROUP BY 1
),

-- 2.  Volume per category for each month
"CATEGORY_MONTH_VOL" AS (
    SELECT
        DATE_TRUNC('month', s."date")         AS "month_start",
        s."category_name",
        SUM(s."volume_sold_liters")           AS "category_volume_liters"
    FROM IOWA_LIQUOR_SALES.IOWA_LIQUOR_SALES.SALES s
    WHERE s."date" >= '2022-01-01'
      AND s."date" <  DATE_TRUNC('month', CURRENT_DATE)
    GROUP BY 1, 2
),

-- 3.  Percentage contribution of each category each month
"CATEGORY_MONTH_PCT" AS (
    SELECT
        c."month_start",
        c."category_name",
        c."category_volume_liters" / t."total_volume_liters"      AS "pct_of_total"
    FROM "CATEGORY_MONTH_VOL"  c
    JOIN "MONTH_TOTALS"        t
          ON c."month_start" = t."month_start"
),

-- 4.  Keep only categories
--     a) present in at least 24 months, and
--     b) averaging ≥1 % of monthly volume
"QUALIFIED_CATEGORIES" AS (
    SELECT
        "category_name",
        AVG("pct_of_total")                 AS "avg_pct",
        COUNT(*)                            AS "months_present"
    FROM "CATEGORY_MONTH_PCT"
    GROUP BY 1
    HAVING "avg_pct" >= 0.01     -- ≥1 %
       AND "months_present" >= 24
),

-- 5.  Filter the pct table to just those qualified categories
"FILTERED_PCT" AS (
    SELECT p.*
    FROM   "CATEGORY_MONTH_PCT"  p
    JOIN   "QUALIFIED_CATEGORIES" q
           ON p."category_name" = q."category_name"
),

-- 6.  Pairwise correlations of monthly percentages
"PAIR_CORR" AS (
    SELECT
        a."category_name"                               AS "category_1",
        b."category_name"                               AS "category_2",
        CORR(a."pct_of_total", b."pct_of_total")        AS "pearson_corr"
    FROM  "FILTERED_PCT" a
    JOIN  "FILTERED_PCT" b
          ON a."month_start" = b."month_start"
         AND a."category_name" < b."category_name"      -- avoid duplicates / self-joins
    GROUP BY 1, 2
)

-- 7.  Return the pair with the lowest correlation coefficient
SELECT
    "category_1",
    "category_2"
FROM "PAIR_CORR"
ORDER BY "pearson_corr" ASC
LIMIT 1;