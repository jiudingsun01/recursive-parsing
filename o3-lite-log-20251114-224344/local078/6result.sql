WITH max_comp_per_interest AS (
    -- 1. Highest composition value for every interest_id
    SELECT
        interest_id,
        MAX(composition) AS max_composition
    FROM interest_metrics
    GROUP BY interest_id
),
month_of_max AS (
    -- 2. Earliest month-year where that maximum occurs
    SELECT
        mci.interest_id,
        MIN(im.month_year) AS month_year,
        mci.max_composition
    FROM max_comp_per_interest mci
    JOIN interest_metrics im
      ON im.interest_id = mci.interest_id
     AND im.composition = mci.max_composition
    GROUP BY mci.interest_id
),
interest_named AS (
    -- 3. Attach interest names
    SELECT
        mom.month_year,
        COALESCE(imap.interest_name, 'Unknown') AS interest_name,
        mom.max_composition
    FROM month_of_max mom
    LEFT JOIN interest_map imap
           ON imap.id = mom.interest_id
),
top_10 AS (
    -- 4a. Top 10 interests by max composition
    SELECT
        'Top 10'           AS group_type,
        month_year,
        interest_name,
        max_composition
    FROM interest_named
    ORDER BY max_composition DESC
    LIMIT 10
),
bottom_10 AS (
    -- 4b. Bottom 10 interests by max composition
    SELECT
        'Bottom 10'        AS group_type,
        month_year,
        interest_name,
        max_composition
    FROM interest_named
    ORDER BY max_composition ASC
    LIMIT 10
)
-- 5. Combine and present
SELECT
    group_type       AS "Category Group",
    month_year       AS "Time (MM-YYYY)",
    interest_name    AS "Interest Name",
    max_composition  AS "Composition Value"
FROM (
    SELECT * FROM top_10
    UNION ALL
    SELECT * FROM bottom_10
)
ORDER BY
    CASE group_type WHEN 'Top 10' THEN 0 ELSE 1 END,
    max_composition DESC;