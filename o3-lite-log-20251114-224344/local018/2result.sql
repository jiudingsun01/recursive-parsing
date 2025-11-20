WITH collisions_year AS (
    SELECT ci.db_year,
           c.pcf_violation_category
    FROM collisions AS c
    JOIN case_ids AS ci
      ON c.case_id = ci.case_id
    WHERE ci.db_year IN (2011, 2021)
      AND c.pcf_violation_category IS NOT NULL
),
shares AS (
    SELECT
        db_year,
        pcf_violation_category,
        COUNT(*)                                                     AS cnt,
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (PARTITION BY db_year) AS share_pct
    FROM collisions_year
    GROUP BY db_year, pcf_violation_category
),
top_cat AS (         -- most common violation category in 2021
    SELECT pcf_violation_category
    FROM shares
    WHERE db_year = 2021
    ORDER BY share_pct DESC
    LIMIT 1
),
selected AS (        -- shares of that category in 2011 and 2021
    SELECT db_year, share_pct
    FROM shares
    WHERE pcf_violation_category = (SELECT pcf_violation_category FROM top_cat)
      AND db_year IN (2011, 2021)
)
SELECT
    ROUND(
        COALESCE((SELECT share_pct FROM selected WHERE db_year = 2011), 0)
        - 
        COALESCE((SELECT share_pct FROM selected WHERE db_year = 2021), 0),
        4
    ) AS percentage_point_decrease;