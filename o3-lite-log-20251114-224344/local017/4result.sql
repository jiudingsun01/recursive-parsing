WITH cause_counts AS (     -- 1. crashes per (year , primary cause)
    SELECT
        CAST(substr("collision_date",1,4) AS INTEGER)  AS yr,
        "primary_collision_factor"                     AS cause,
        COUNT(*)                                       AS cnt
    FROM "collisions"
    WHERE "collision_date" IS NOT NULL
      AND "primary_collision_factor" IS NOT NULL
    GROUP BY yr, cause
),
ranked AS (                -- 2. rank causes inside every year
    SELECT
        yr,
        cause,
        cnt,
        DENSE_RANK() OVER (PARTITION BY yr
                           ORDER BY cnt DESC) AS rnk
    FROM cause_counts
),
top2 AS (                  -- 3. keep causes whose rank ≤ 2
    SELECT yr, cause
    FROM ranked
    WHERE rnk <= 2
),
pair_keys AS (             -- 4. canonical key for each year's top-2 causes
    SELECT
        yr,
        (SELECT GROUP_CONCAT(cause,'|')
           FROM (SELECT DISTINCT cause
                   FROM top2 t2
                  WHERE t2.yr = t1.yr
                  ORDER BY cause) ) AS cause_pair
    FROM top2 t1
    GROUP BY yr
),
pair_freq AS (             -- 5. how many years share each pair
    SELECT
        cause_pair,
        COUNT(*) AS yr_cnt
    FROM pair_keys
    GROUP BY cause_pair
),
dominant_pair AS (         -- 6. the pair seen in the most years
    SELECT cause_pair
    FROM pair_freq
    ORDER BY yr_cnt DESC, cause_pair
    LIMIT 1
)
-- 7. years whose two most common causes differ from the dominant pair
SELECT
    yr AS year_with_different_top_two_causes
FROM pair_keys
WHERE cause_pair <> (SELECT cause_pair FROM dominant_pair)
ORDER BY yr;