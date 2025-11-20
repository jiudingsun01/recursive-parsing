WITH max_comp AS (
    /* 1.  Find the record that holds the highest composition
          value for every interest category */
    SELECT
        im.interest_id,
        im.month_year,
        im.composition,
        ROW_NUMBER() OVER (
            PARTITION BY im.interest_id
            ORDER BY im.composition DESC, im.month_year     /* tie-breaker: earliest month */
        ) AS rn
    FROM interest_metrics AS im
),
peak AS (
    /* 2.  Keep only those peak rows (rn = 1) */
    SELECT
        interest_id,
        month_year,
        composition
    FROM max_comp
    WHERE rn = 1
),
peak_named AS (
    /* 3.  Attach the readable interest name */
    SELECT
        p.month_year,
        m.interest_name,
        p.composition
    FROM peak          AS p
    JOIN interest_map  AS m
          ON m.id = p.interest_id
),
top_10 AS (
    /* 4.  Top-10 categories by their peak composition */
    SELECT
        month_year  AS time,
        interest_name,
        ROUND(composition, 4) AS composition
    FROM peak_named
    ORDER BY composition DESC, interest_name
    LIMIT 10
),
bottom_10 AS (
    /* 5.  Bottom-10 categories by their peak composition */
    SELECT
        month_year  AS time,
        interest_name,
        ROUND(composition, 4) AS composition
    FROM peak_named
    ORDER BY composition ASC, interest_name
    LIMIT 10
)

/* 6.  Final output: top 10 followed by bottom 10 */
SELECT * FROM top_10
UNION ALL
SELECT * FROM bottom_10;