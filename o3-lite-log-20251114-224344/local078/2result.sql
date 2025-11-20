WITH max_comp AS (   /* highest composition for every interest_id */
    SELECT 
        interest_id,
        MAX(composition) AS max_comp
    FROM interest_metrics
    GROUP BY interest_id
),
max_comp_month AS (  /* rows where that highest composition occurs */
    SELECT 
        im.interest_id,
        im.month_year,
        im.composition
    FROM interest_metrics AS im
    JOIN max_comp        AS mc
          ON  im.interest_id = mc.interest_id
          AND im.composition = mc.max_comp
),
dedup AS (            /* if several months tie on the max – keep the earliest one */
    SELECT
        interest_id,
        MIN(month_year) AS month_year,   -- earliest MM-YYYY for the max
        composition
    FROM max_comp_month
    GROUP BY interest_id, composition
),
with_names AS (       /* add interest names */
    SELECT
        d.interest_id,
        d.month_year,
        d.composition,
        imap.interest_name
    FROM dedup d
    JOIN interest_map imap
      ON imap.id = d.interest_id
),
top10 AS (            /* 10 highest max-composition interests */
    SELECT *
    FROM   with_names
    ORDER BY composition DESC
    LIMIT 10
),
bottom10 AS (         /* 10 lowest max-composition interests */
    SELECT *
    FROM   with_names
    ORDER BY composition ASC
    LIMIT 10
)
SELECT 
    month_year   AS "Time",
    interest_name AS "Interest Name",
    ROUND(composition,4) AS "Composition"
FROM top10

UNION ALL

SELECT 
    month_year,
    interest_name,
    ROUND(composition,4)
FROM bottom10;