/*  Find the two eligible liquor categories (see problem description) with the
    lowest Pearson correlation of their monthly percentage shares
    from 2022-01-01 through the last fully-completed month.            */

WITH params AS (
    /* Last fully–completed month = first day of current month ‑ 1 month */
    SELECT DATEADD(month, -1, DATE_TRUNC('month', CURRENT_DATE())) AS LAST_FULL_MONTH
),

/* 1. Monthly volume for every category */
category_month_volume AS (
    SELECT
        DATE_TRUNC('month', "date")                      AS MONTH_START,
        "category_name"                                  AS CATEGORY_NAME,
        SUM("volume_sold_liters")                        AS VOLUME_LITERS
    FROM IOWA_LIQUOR_SALES.IOWA_LIQUOR_SALES.SALES, params
    WHERE "date" >= '2022-01-01'
      AND "date" < DATEADD(month, 1, params.LAST_FULL_MONTH)   /* include the entire last full month */
    GROUP BY
        MONTH_START,
        CATEGORY_NAME
),

/* 2. Total monthly volume (all categories) */
month_totals AS (
    SELECT
        MONTH_START,
        SUM(VOLUME_LITERS) AS MONTH_TOTAL
    FROM category_month_volume
    GROUP BY MONTH_START
),

/* 3. Monthly percentage share for each category */
category_month_pct AS (
    SELECT
        v.MONTH_START,
        v.CATEGORY_NAME,
        v.VOLUME_LITERS / t.MONTH_TOTAL        AS PCT_OF_MONTH
    FROM category_month_volume v
    JOIN month_totals t
      ON v.MONTH_START = t.MONTH_START
),

/* 4. Categories present in ≥ 24 months AND averaging ≥ 1 % share */
eligible_categories AS (
    SELECT
        CATEGORY_NAME,
        COUNT(*)                              AS MONTHS_PRESENT,
        AVG(PCT_OF_MONTH)                     AS AVG_PCT
    FROM category_month_pct
    GROUP BY CATEGORY_NAME
    HAVING COUNT(*) >= 24
       AND AVG(PCT_OF_MONTH) >= 0.01
),

/* 5. Filter to only eligible categories */
eligible_pct AS (
    SELECT
        p.MONTH_START,
        p.CATEGORY_NAME,
        p.PCT_OF_MONTH
    FROM category_month_pct p
    JOIN eligible_categories e
      ON p.CATEGORY_NAME = e.CATEGORY_NAME
),

/* 6. Compute Pearson correlation for every unordered pair of eligible categories */
pair_correlations AS (
    SELECT
        a.CATEGORY_NAME                                    AS CATEGORY_1,
        b.CATEGORY_NAME                                    AS CATEGORY_2,
        CORR(a.PCT_OF_MONTH, b.PCT_OF_MONTH)               AS CORR_COEFF
    FROM eligible_pct a
    JOIN eligible_pct b
      ON a.MONTH_START = b.MONTH_START
     AND a.CATEGORY_NAME < b.CATEGORY_NAME                 /* avoid duplicates & self-pairs */
    GROUP BY
        a.CATEGORY_NAME,
        b.CATEGORY_NAME
),

/* 7. Pick the pair with the lowest correlation */
lowest_corr_pair AS (
    SELECT
        CATEGORY_1,
        CATEGORY_2,
        CORR_COEFF
    FROM pair_correlations
    ORDER BY CORR_COEFF
    LIMIT 1
)

SELECT
    CATEGORY_1 AS LOWEST_CORRELATED_CATEGORY_1,
    CATEGORY_2 AS LOWEST_CORRELATED_CATEGORY_2
FROM lowest_corr_pair;