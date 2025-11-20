WITH yearly_counts AS (
    SELECT
        c."pcf_violation_category"              AS category,
        ci."db_year"                            AS year,
        COUNT(*)                                AS cnt
    FROM "collisions" AS c
    JOIN "case_ids"  AS ci
         ON ci."case_id" = c."case_id"
    WHERE ci."db_year" IN (2011, 2021)
      AND c."pcf_violation_category" IS NOT NULL
    GROUP BY category, year
),
year_totals AS (
    SELECT
        ci."db_year"       AS year,
        COUNT(*)           AS total_cnt
    FROM "collisions" AS c
    JOIN "case_ids"  AS ci
         ON ci."case_id" = c."case_id"
    WHERE ci."db_year" IN (2011, 2021)
    GROUP BY year
),
shares AS (
    SELECT
        yc.category,
        yc.year,
        100.0 * yc.cnt / yt.total_cnt  AS pct_share
    FROM yearly_counts AS yc
    JOIN year_totals  AS yt
         ON yc.year = yt.year
),
top_category AS (          -- most common violation category in 2021
    SELECT category
    FROM shares
    WHERE year = 2021
    ORDER BY pct_share DESC
    LIMIT 1
),
paired_shares AS (
    SELECT
        s.category,
        MAX(CASE WHEN s.year = 2011 THEN s.pct_share END) AS pct_2011,
        MAX(CASE WHEN s.year = 2021 THEN s.pct_share END) AS pct_2021
    FROM shares AS s
    JOIN top_category AS tc
         ON s.category = tc.category
)
SELECT
    ROUND(pct_2011 - pct_2021, 4) AS percentage_point_decrease
FROM paired_shares;