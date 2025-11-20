WITH max_comp AS (
    /* 1.  Find the maximum composition for every interest */
    SELECT
        interest_id,
        month_year,
        composition,
        RANK() OVER (
            PARTITION BY interest_id
            ORDER BY composition DESC, month_year ASC
        ) AS rn
    FROM interest_metrics
),
best_per_interest AS (
    /* 2.  Keep only the row that contains that maximum value */
    SELECT
        interest_id,
        month_year,
        composition
    FROM max_comp
    WHERE rn = 1
),
with_names AS (
    /* 3.  Attach the readable interest name */
    SELECT
        b.month_year,
        im.interest_name,
        b.composition
    FROM best_per_interest   AS b
    JOIN interest_map        AS im
          ON im.id = b.interest_id
),
top10 AS (
    /* 4a. Top-10 highest max-composition interests */
    SELECT *
    FROM with_names
    ORDER BY composition DESC
    LIMIT 10
),
bottom10 AS (
    /* 4b. Bottom-10 lowest max-composition interests */
    SELECT *
    FROM with_names
    ORDER BY composition ASC
    LIMIT 10
)
SELECT
    time,
    interest_name,
    composition
FROM (
    /* 5. Union the two result sets and keep a flag for ordering */
    SELECT
        month_year AS time,
        interest_name,
        ROUND(composition,4) AS composition,
        1 AS grp
    FROM top10

    UNION ALL

    SELECT
        month_year AS time,
        interest_name,
        ROUND(composition,4) AS composition,
        2 AS grp
    FROM bottom10
)
/* 6.  Present top-10 (descending) first, then bottom-10 (ascending) */
ORDER BY
      grp,
      CASE WHEN grp = 1 THEN composition END DESC,
      CASE WHEN grp = 2 THEN composition END ASC;