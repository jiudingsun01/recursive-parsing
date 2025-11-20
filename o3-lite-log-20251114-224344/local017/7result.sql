WITH per_year AS (
    /* 1.  Count every primary collision factor (cause) by accident year */
    SELECT 
        CAST(strftime('%Y', "collision_date") AS INTEGER)          AS year,
        "pcf_violation_category"                                   AS cause,
        COUNT(*)                                                   AS cnt
    FROM "collisions"
    WHERE "pcf_violation_category" IS NOT NULL
    GROUP BY year, cause
), ranked AS (
    /* 2.  Keep only the two most frequent causes in each year */
    SELECT
        year,
        cause,
        cnt,
        ROW_NUMBER() OVER (PARTITION BY year ORDER BY cnt DESC, cause) AS rn
    FROM per_year
), top2 AS (
    SELECT year, cause
    FROM ranked
    WHERE rn <= 2
), year_pairs AS (
    /* 3.  Build an (alphabetically-sorted) pair string for the two top causes of each year */
    SELECT
        year,
        GROUP_CONCAT(cause, ' | ' ORDER BY cause) AS cause_pair
    FROM top2
    GROUP BY year
), common_pair AS (
    /* 4.  Find the pair that appears most frequently across years */
    SELECT cause_pair
    FROM year_pairs
    GROUP BY cause_pair
    ORDER BY COUNT(*) DESC
    LIMIT 1
)
/* 5.  Return the year(s) whose two most common causes differ from the prevailing pair */
SELECT year
FROM year_pairs
WHERE cause_pair <> (SELECT cause_pair FROM common_pair)
ORDER BY year;