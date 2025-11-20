WITH months AS (   -- months from Jan-2022 through last full month
    SELECT DISTINCT DATE_TRUNC('month', "date") AS MONTH
    FROM IOWA_LIQUOR_SALES.IOWA_LIQUOR_SALES.SALES
    WHERE "date" >= '2022-01-01'
      AND "date" < DATE_TRUNC('month', CURRENT_DATE)        -- exclude current partial month
),
monthly_category_volume AS (  -- litres per category per month
    SELECT
        DATE_TRUNC('month', "date") AS MONTH,
        "category_name"            AS CATEGORY_NAME,        -- make case-insensitive
        SUM("volume_sold_liters")  AS VOLUME_LITERS
    FROM IOWA_LIQUOR_SALES.IOWA_LIQUOR_SALES.SALES
    WHERE "date" >= '2022-01-01'
      AND "date" < DATE_TRUNC('month', CURRENT_DATE)
    GROUP BY 1, 2
),
monthly_totals AS (   -- total litres each month
    SELECT MONTH, SUM(VOLUME_LITERS) AS TOTAL_LITRES
    FROM monthly_category_volume
    GROUP BY MONTH
),
monthly_category_pct AS (   -- category share of monthly volume
    SELECT
        v.MONTH,
        v.CATEGORY_NAME,
        v.VOLUME_LITERS / t.TOTAL_LITRES AS PCT_OF_MONTH     -- fraction (0–1)
    FROM monthly_category_volume v
    JOIN monthly_totals t
      ON v.MONTH = t.MONTH
),
qualifying_categories AS (  -- categories with ≥24 months & ≥1 % avg share
    SELECT
        CATEGORY_NAME,
        COUNT(*)            AS MONTHS_WITH_SALES,
        AVG(PCT_OF_MONTH)   AS AVG_MONTHLY_PCT
    FROM monthly_category_pct
    GROUP BY CATEGORY_NAME
    HAVING MONTHS_WITH_SALES >= 24
       AND AVG_MONTHLY_PCT >= 0.01        -- 1 % threshold
),
category_month_matrix AS (  -- complete matrix (fill 0 when no sales)
    SELECT
        m.MONTH,
        q.CATEGORY_NAME,
        COALESCE(p.PCT_OF_MONTH, 0) AS PCT_OF_MONTH
    FROM months m
    CROSS JOIN qualifying_categories q
    LEFT JOIN monthly_category_pct p
           ON p.MONTH = m.MONTH
          AND p.CATEGORY_NAME = q.CATEGORY_NAME
),
pairwise_corr AS (   -- Pearson correlation for every pair
    SELECT
        c1.CATEGORY_NAME AS CATEGORY1,
        c2.CATEGORY_NAME AS CATEGORY2,
        CORR(c1.PCT_OF_MONTH, c2.PCT_OF_MONTH) AS PEARSON_CORR
    FROM category_month_matrix c1
    JOIN category_month_matrix c2
      ON c1.MONTH = c2.MONTH
     AND c1.CATEGORY_NAME < c2.CATEGORY_NAME
    GROUP BY CATEGORY1, CATEGORY2
)
SELECT CATEGORY1, CATEGORY2
FROM pairwise_corr
ORDER BY PEARSON_CORR   -- lowest first
LIMIT 1;