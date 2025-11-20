WITH
    max_date_cte AS (  -- find latest date in the data
        SELECT MAX("date") AS max_date
        FROM IOWA_LIQUOR_SALES.IOWA_LIQUOR_SALES."SALES"
    ),

    -- determine the first day AFTER the last fully completed month
    end_exclusive_cte AS (
        SELECT CASE
                 WHEN max_date = LAST_DAY(max_date)
                 THEN DATEADD(month, 1, DATE_TRUNC('month', max_date))
                 ELSE DATE_TRUNC('month', max_date)
               END AS end_exclusive
        FROM max_date_ctE
    ),

    -- monthly volume by category (liters) within the required window
    category_month_volume AS (
        SELECT
            DATE_TRUNC('month', s."date")      AS month,
            s."category_name",
            SUM(s."volume_sold_liters")        AS category_volume
        FROM IOWA_LIQUOR_SALES.IOWA_LIQUOR_SALES."SALES"  s
        CROSS JOIN end_exclusive_cte
        WHERE s."date" >= '2022-01-01'
          AND s."date" <  end_exclusive
        GROUP BY 1, 2
    ),

    -- total monthly volume across all categories
    month_total AS (
        SELECT
            month,
            SUM(category_volume) AS total_volume
        FROM category_month_volume
        GROUP BY month
    ),

    -- percentage share of each category per month
    monthly_pct AS (
        SELECT
            v.month,
            v."category_name",
            v.category_volume / t.total_volume AS pct
        FROM category_month_volume v
        JOIN month_total t USING (month)
    ),

    -- categories that appear in at least 24 months and average ≥ 1 % share
    qualified_categories AS (
        SELECT
            "category_name"
        FROM monthly_pct
        GROUP BY "category_name"
        HAVING COUNT(*) >= 24
           AND AVG(pct)   >= 0.01
    ),

    -- keep only data for the qualifying categories
    filtered_monthly_pct AS (
        SELECT
            m.month,
            m."category_name",
            m.pct
        FROM monthly_pct m
        JOIN qualified_categories q
          ON m."category_name" = q."category_name"
    ),

    -- compute Pearson correlations between every pair of qualifying categories
    pair_corr AS (
        SELECT
            f1."category_name"                        AS category1,
            f2."category_name"                        AS category2,
            CORR(f1.pct, f2.pct)                      AS corr_value
        FROM filtered_monthly_pct f1
        JOIN filtered_monthly_pct f2
          ON f1.month = f2.month
         AND f1."category_name" < f2."category_name"  -- avoid duplicates & self-joins
        GROUP BY category1, category2
    )

-- lowest correlation pair
SELECT
    category1,
    category2
FROM pair_corr
ORDER BY corr_value
LIMIT 1;