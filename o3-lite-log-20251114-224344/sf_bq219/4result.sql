WITH last_full_month AS (   -- last *completed* month in the data
    SELECT DATEADD(month, -1, DATE_TRUNC('month', MAX("date"))) AS month_start
    FROM IOWA_LIQUOR_SALES.IOWA_LIQUOR_SALES.SALES
),

/* list of months from 2022-01 through the last completed month */
months AS (
    SELECT DATEADD(month, seq4(), '2022-01-01'::date) AS month_start
    FROM TABLE(GENERATOR(ROWCOUNT => 500))
    CROSS JOIN last_full_month
    WHERE DATEADD(month, seq4(), '2022-01-01'::date) 
          <= (SELECT month_start FROM last_full_month)
),

/* monthly sales dollars per category (only months in range) */
monthly_sales AS (
    SELECT
        DATE_TRUNC('month', "date")              AS month,
        "category_name",
        SUM("sale_dollars")                      AS sales
    FROM IOWA_LIQUOR_SALES.IOWA_LIQUOR_SALES.SALES
    WHERE "date" >= '2022-01-01'
      AND "date" < DATEADD(month, 1, (SELECT month_start FROM last_full_month))
    GROUP BY month, "category_name"
),

/* total sales each month */
total_sales AS (
    SELECT month, SUM(sales) AS total_sales
    FROM monthly_sales
    GROUP BY month
),

all_categories AS (          -- every category appearing in the period
    SELECT DISTINCT "category_name" FROM monthly_sales
),

/* percentage share of each category every month (missing months = 0) */
category_monthly_share AS (
    SELECT
        m.month_start                             AS month,
        c."category_name",
        COALESCE(ms.sales, 0) / ts.total_sales    AS share
    FROM months m
    CROSS JOIN all_categories            c
    LEFT JOIN monthly_sales         ms  ON ms.month = m.month_start
                                        AND ms."category_name" = c."category_name"
    JOIN total_sales                ts  ON ts.month  = m.month_start
),

/* keep categories whose average monthly share ≥ 1% over ≥ 24 months */
qualifying_categories AS (
    SELECT
        "category_name"
    FROM (
        SELECT
            "category_name",
            AVG(share)  AS avg_share,
            COUNT(*)    AS months_cnt
        FROM category_monthly_share
        GROUP BY "category_name"
    )
    WHERE avg_share >= 0.01     -- 1 % expressed as a fraction
      AND months_cnt >= 24
),

/* compute Pearson correlation for every pair of qualifying categories */
category_correlations AS (
    SELECT
        a."category_name"     AS category1,
        b."category_name"     AS category2,
        CORR(a.share, b.share) AS correlation
    FROM category_monthly_share a
    JOIN category_monthly_share b
          ON a.month = b.month
    JOIN qualifying_categories q1 ON q1."category_name" = a."category_name"
    JOIN qualifying_categories q2 ON q2."category_name" = b."category_name"
    WHERE a."category_name" < b."category_name"      -- avoid duplicates/self-joins
    GROUP BY category1, category2
)

/* lowest‐correlated pair */
SELECT category1,
       category2
FROM category_correlations
ORDER BY correlation
LIMIT 1;