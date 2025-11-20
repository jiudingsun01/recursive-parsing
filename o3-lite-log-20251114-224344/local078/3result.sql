WITH max_composition_per_interest AS (
    /* step 1: find the maximum composition value for every interest_id */
    SELECT 
        CAST(interest_id AS INTEGER)           AS interest_id,
        MAX(composition)                       AS max_composition
    FROM interest_metrics
    GROUP BY CAST(interest_id AS INTEGER)
),
month_of_max AS (
    /* step 2: pick the (earliest) month-year where that maximum occurs */
    SELECT 
        CAST(im.interest_id AS INTEGER)        AS interest_id,
        MIN(im.month_year)                     AS month_year,   -- earliest month if there is a tie
        mc.max_composition
    FROM interest_metrics AS im
    JOIN max_composition_per_interest AS mc
      ON CAST(im.interest_id AS INTEGER) = mc.interest_id
     AND im.composition                 = mc.max_composition
    GROUP BY CAST(im.interest_id AS INTEGER)
),
interest_with_name AS (
    /* step 3: bring in the interest names */
    SELECT
        mo.month_year                       AS time,
        imap.interest_name,
        ROUND(mo.max_composition, 4)        AS composition
    FROM month_of_max  AS mo
    JOIN interest_map AS imap
      ON imap.id = mo.interest_id
),
top_10 AS (
    SELECT *
    FROM interest_with_name
    ORDER BY composition DESC
    LIMIT 10
),
bottom_10 AS (
    SELECT *
    FROM interest_with_name
    ORDER BY composition ASC
    LIMIT 10
)
SELECT time, interest_name, composition
FROM top_10
UNION ALL
SELECT time, interest_name, composition
FROM bottom_10;