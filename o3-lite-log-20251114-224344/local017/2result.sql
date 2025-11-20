WITH jc AS (      -- join collisions with years
    SELECT ci."db_year"      AS year,
           c."pcf_violation_category" AS category
    FROM "collisions" c
    JOIN "case_ids"  ci
          ON ci."case_id" = c."case_id"
    WHERE c."pcf_violation_category" IS NOT NULL
),
ranked AS (        -- count occurrences of every cause per year & rank them
    SELECT year,
           category,
           COUNT(*)                       AS cnt,
           RANK() OVER (PARTITION BY year
                        ORDER BY COUNT(*) DESC) AS rnk
    FROM jc
    GROUP BY year, category
),
top_two AS (       -- keep only the two most common causes for each year
    SELECT year, category, cnt
    FROM   ranked
    WHERE  rnk <= 2
),
top_two_set AS (   -- concatenate the (ordered) two-cause set for every year
    SELECT  year,
            (SELECT group_concat(category,'|')
               FROM (SELECT category, cnt
                       FROM top_two t2
                      WHERE t2.year = t1.year
                      ORDER BY cnt DESC, category) ) AS top2_combination
    FROM    top_two t1
    GROUP BY year
),
common_combo AS (  -- identify the combination that occurs in most years
    SELECT top2_combination
    FROM   top_two_set
    GROUP  BY top2_combination
    ORDER  BY COUNT(*) DESC
    LIMIT 1
)
-- list the years whose two most common causes differ from the usual pattern
SELECT year
FROM   top_two_set
WHERE  top2_combination <> (SELECT top2_combination FROM common_combo)
ORDER BY year;