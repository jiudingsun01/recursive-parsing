WITH yearly_totals AS (
    SELECT 
        ci.db_year AS year,
        COUNT(*) AS total_collisions
    FROM collisions AS c
    JOIN case_ids AS ci
        ON ci.case_id = c.case_id
    GROUP BY ci.db_year
),
category_totals AS (
    SELECT 
        ci.db_year AS year,
        c.pcf_violation_category AS category,
        COUNT(*) AS category_collisions
    FROM collisions AS c
    JOIN case_ids AS ci
        ON ci.case_id = c.case_id
    GROUP BY ci.db_year, c.pcf_violation_category
),
top_category_2021 AS (   -- most frequent violation category in 2021
    SELECT category
    FROM category_totals
    WHERE year = 2021
    ORDER BY category_collisions DESC
    LIMIT 1
),
category_shares AS (
    SELECT 
        ct.year,
        ct.category,
        100.0 * ct.category_collisions / yt.total_collisions AS share_pct
    FROM category_totals AS ct
    JOIN yearly_totals AS yt
        ON yt.year = ct.year
    WHERE ct.category = (SELECT category FROM top_category_2021)
      AND ct.year IN (2011, 2021)
),
percentage_point_change AS (
    SELECT
        (SELECT share_pct FROM category_shares WHERE year = 2011) -
        (SELECT share_pct FROM category_shares WHERE year = 2021) AS pct_point_decrease
)
SELECT ROUND(pct_point_decrease, 4) AS percentage_point_decrease
FROM percentage_point_change;