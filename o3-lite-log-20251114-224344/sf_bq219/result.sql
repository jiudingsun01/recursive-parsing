WITH month_stats AS (  -- find months (from 2022-01-01) that have data on their last calendar day
    SELECT
        DATE_TRUNC('MONTH', "date")           AS month,
        MAX("date")                           AS max_date_in_month
    FROM IOWA_LIQUOR_SALES.IOWA_LIQUOR_SALES.SALES
    WHERE "date" >= '2022-01-01'
    GROUP BY 1
),
complete_months AS (   -- only keep “fully completed” months
    SELECT month
    FROM   month_stats
    WHERE  max_date_in_month = LAST_DAY(month)
),
monthly_category_sales AS (   -- monthly $ sales per category for the completed months
    SELECT
        DATE_TRUNC('MONTH', s."date")         AS month,
        s."category_name",
        SUM(s."sale_dollars")                 AS cat_month_sales
    FROM   IOWA_LIQUOR_SALES.IOWA_LIQUOR_SALES.SALES s
    JOIN   complete_months cm
           ON cm.month = DATE_TRUNC('MONTH', s."date")
    GROUP  BY 1,2
),
monthly_totals AS (     -- monthly total $ sales (all categories)
    SELECT
        month,
        SUM(cat_month_sales)                  AS month_total_sales
    FROM   monthly_category_sales
    GROUP  BY 1
),
monthly_shares AS (     -- category’s share of each month’s total sales
    SELECT
        mcs.month,
        mcs."category_name",
        mcs.cat_month_sales / mt.month_total_sales  AS share
    FROM   monthly_category_sales mcs
    JOIN   monthly_totals mt
           ON mt.month = mcs.month
),
qualified_categories AS (  -- categories with ≥24 months of data AND ≥1 % average share
    SELECT  "category_name"
    FROM    monthly_shares
    GROUP BY "category_name"
    HAVING  COUNT(*) >= 24
         AND AVG(share) >= 0.01
),
months AS (              -- list of completed months
    SELECT month FROM complete_months
),
shares_filled AS (       -- ensure every qualified category has a row for every month (fill 0)
    SELECT
        m.month,
        qc."category_name",
        COALESCE(ms.share, 0.0) AS share
    FROM   months m
    CROSS JOIN qualified_categories qc
    LEFT  JOIN monthly_shares ms
           ON  ms.month = m.month
           AND ms."category_name" = qc."category_name"
),
pair_correlations AS (   -- Pearson correlation of monthly shares for every category pair
    SELECT
        sf1."category_name"                    AS category1,
        sf2."category_name"                    AS category2,
        CORR(sf1.share, sf2.share)             AS corr_coeff
    FROM   shares_filled sf1
    JOIN   shares_filled sf2
           ON  sf1.month = sf2.month
           AND sf1."category_name" < sf2."category_name"
    GROUP BY
        sf1."category_name",
        sf2."category_name"
)
-- return the pair with the lowest correlation coefficient
SELECT
    category1 AS "CATEGORY_1",
    category2 AS "CATEGORY_2"
FROM   pair_correlations
ORDER BY corr_coeff
LIMIT 1;