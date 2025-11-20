WITH
    max_dt AS (  -- newest date in the dataset
        SELECT MAX("date") AS max_date
        FROM IOWA_LIQUOR_SALES.IOWA_LIQUOR_SALES.SALES
    ),
    cutoff AS (  -- last fully-completed month = month prior to the month of max(date)
        SELECT DATEADD(month, -1, DATE_TRUNC('month', max_date)) AS cutoff_month
        FROM max_dt
    ),

/* 1.  Monthly sales ($) by liquor category from 2022-01-01 up to the cutoff month */
    monthly_raw AS (
        SELECT
            DATE_TRUNC('month', "date")          AS month,
            "category_name",
            SUM("sale_dollars")                  AS category_sales
        FROM IOWA_LIQUOR_SALES.IOWA_LIQUOR_SALES.SALES  s
        CROSS JOIN cutoff c
        WHERE "date" >= '2022-01-01'
          AND DATE_TRUNC('month', "date") <= c.cutoff_month
          AND "category_name" IS NOT NULL
        GROUP BY month, "category_name"
    ),

/* 2.  Total sales per month and each category’s monthly share (%) */
    monthly_totals AS (
        SELECT month, SUM(category_sales) AS total_sales
        FROM monthly_raw
        GROUP BY month
    ),
    monthly_pct AS (
        SELECT
            r.month,
            r."category_name",
            r.category_sales / t.total_sales AS pct_sales
        FROM monthly_raw r
        JOIN monthly_totals t USING (month)
    ),

/* 3.  Create complete month–category grid so that missing months are treated as 0 % */
    months_list     AS (SELECT DISTINCT month FROM monthly_pct),
    categories_list AS (SELECT DISTINCT "category_name" FROM monthly_pct),
    cat_month_pct AS (
        SELECT
            c."category_name",
            m.month,
            COALESCE(p.pct_sales, 0.0) AS pct_sales
        FROM categories_list c
        CROSS JOIN months_list m
        LEFT JOIN monthly_pct p
          ON p."category_name" = c."category_name" AND p.month = m.month
    ),

/* 4.  Keep categories that:
        • span at least 24 months, and
        • average ≥ 1 % of monthly sales */
    cat_stats AS (
        SELECT
            "category_name",
            COUNT(*)                 AS months_total,
            AVG(pct_sales)           AS avg_pct
        FROM cat_month_pct
        GROUP BY "category_name"
        HAVING COUNT(*) >= 24
           AND AVG(pct_sales) >= 0.01
    ),
    filtered AS (
        SELECT cmp.*
        FROM cat_month_pct cmp
        JOIN cat_stats  cs
          ON cmp."category_name" = cs."category_name"
    ),

/* 5.  Pairwise Pearson correlations of the monthly % series */
    pair_corr AS (
        SELECT
            f1."category_name"                     AS category_a,
            f2."category_name"                     AS category_b,
            CORR(f1.pct_sales, f2.pct_sales)       AS corr_coeff
        FROM filtered f1
        JOIN filtered f2
          ON f1.month = f2.month
         AND f1."category_name" < f2."category_name"   -- avoid duplicates & self-pairs
        GROUP BY category_a, category_b
    )

/* 6.  The two categories with the lowest correlation */
SELECT
    category_a AS category_name_1,
    category_b AS category_name_2
FROM pair_corr
ORDER BY corr_coeff
LIMIT 1;