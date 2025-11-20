WITH cause_counts AS (
    -- count crashes per cause (pcf_violation_category) in each year
    SELECT 
        ci.db_year                              AS year,
        c."pcf_violation_category"              AS cause,
        COUNT(*)                                AS cnt
    FROM collisions AS c
    JOIN case_ids  AS ci
          ON ci."case_id" = c."case_id"
    WHERE c."pcf_violation_category" IS NOT NULL
    GROUP BY ci.db_year, c."pcf_violation_category"
),
ranked_causes AS (
    -- rank causes by frequency inside each year
    SELECT
        year,
        cause,
        cnt,
        ROW_NUMBER() OVER (PARTITION BY year ORDER BY cnt DESC, cause) AS rn
    FROM cause_counts
),
top_two AS (
    -- keep only the two most frequent causes per year
    SELECT
        year,
        MAX(CASE WHEN rn = 1 THEN cause END) AS top1,
        MAX(CASE WHEN rn = 2 THEN cause END) AS top2
    FROM ranked_causes
    WHERE rn <= 2
    GROUP BY year
),
signature AS (
    -- build a signature string for the pair of top causes
    SELECT
        year,
        (COALESCE(top1, '') || '|' || COALESCE(top2, '')) AS top_pair
    FROM top_two
),
unique_pairs AS (
    -- find which top-cause pairs occur in only one year
    SELECT
        top_pair
    FROM signature
    GROUP BY top_pair
    HAVING COUNT(*) = 1
)
-- final answer: year(s) whose two most common causes are unique
SELECT 
    year
FROM signature
WHERE top_pair IN (SELECT top_pair FROM unique_pairs)
ORDER BY year;