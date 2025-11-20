WITH best AS (
    /* 1. Pick the highest-composition row for every interest_id */
    SELECT
        im.interest_id,
        im.month_year,
        im.composition,
        ROW_NUMBER() OVER (
            PARTITION BY im.interest_id
            ORDER BY im.composition DESC,
                     im._year ASC,
                     im._month ASC        -- earliest month if tie
        ) AS rn
    FROM interest_metrics AS im
),
best_comp AS (
    /* 2. Keep only those highest-composition rows */
    SELECT
        interest_id,
        month_year,
        composition
    FROM best
    WHERE rn = 1
),
top10 AS (
    /* 3. Ten largest of those “best” compositions */
    SELECT
        bc.month_year  AS time,
        imap.interest_name,
        bc.composition,
        ROW_NUMBER() OVER (ORDER BY bc.composition DESC) AS ord
    FROM best_comp AS bc
    JOIN interest_map AS imap
      ON imap.id = bc.interest_id
    ORDER BY bc.composition DESC
    LIMIT 10
),
bottom10 AS (
    /* 4. Ten smallest of those “best” compositions */
    SELECT
        bc.month_year  AS time,
        imap.interest_name,
        bc.composition,
        ROW_NUMBER() OVER (ORDER BY bc.composition ASC) AS ord
    FROM best_comp AS bc
    JOIN interest_map AS imap
      ON imap.id = bc.interest_id
    ORDER BY bc.composition ASC
    LIMIT 10
)
SELECT
    list_type,
    "MM-YYYY",
    interest_name,
    ROUND(composition, 4) AS composition
FROM (
    /* top 10 block */
    SELECT
        'Top 10'               AS list_type,
        t.time                 AS "MM-YYYY",
        t.interest_name,
        t.composition,
        t.ord,
        1                      AS grp_order
    FROM top10 AS t

    UNION ALL

    /* bottom 10 block */
    SELECT
        'Bottom 10'            AS list_type,
        b.time                 AS "MM-YYYY",
        b.interest_name,
        b.composition,
        b.ord,
        2                      AS grp_order
    FROM bottom10 AS b
)
ORDER BY
    grp_order,
    ord;