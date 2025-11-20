WITH yearly_counts AS (                       -- count crashes by year & cause
    SELECT 
        ci.db_year,
        c."pcf_violation_category"   AS cause,
        COUNT(*)                     AS cnt
    FROM collisions AS c
    JOIN case_ids  AS ci
          ON ci."case_id" = c."case_id"
    WHERE c."pcf_violation_category" IS NOT NULL
    GROUP BY ci.db_year, c."pcf_violation_category"
),

ranked AS (                                   -- rank causes within each year
    SELECT
        db_year,
        cause,
        cnt,
        ROW_NUMBER() OVER (PARTITION BY db_year ORDER BY cnt DESC) AS rn
    FROM yearly_counts
),

top1 AS ( SELECT db_year, cause AS c1 FROM ranked WHERE rn = 1 ),
top2 AS ( SELECT db_year, cause AS c2 FROM ranked WHERE rn = 2 ),

year_pairs AS (                               -- top-2 causes per year
    SELECT 
        t1.db_year,
        t1.c1,
        t2.c2,
        (t1.c1 || ' | ' || t2.c2) AS pair_key
    FROM top1 t1
    JOIN top2 t2 USING (db_year)
),

pair_freq AS (                                -- how many years share the same top-2 pair
    SELECT 
        pair_key,
        COUNT(*) AS year_count
    FROM year_pairs
    GROUP BY pair_key
),

common_pair AS (                              -- most common top-2 pair
    SELECT pair_key
    FROM pair_freq
    ORDER BY year_count DESC
    LIMIT 1
)

SELECT 
    yp.db_year
FROM year_pairs AS yp
LEFT JOIN common_pair AS cp
       ON yp.pair_key = cp.pair_key
WHERE cp.pair_key IS NULL                    -- years whose top-2 differ
ORDER BY yp.db_year;