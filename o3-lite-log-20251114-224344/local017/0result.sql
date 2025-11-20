WITH yearly_cause_counts AS (          -- count crashes per (year, cause)
    SELECT
        ci.db_year              AS year,
        c."pcf_violation_category"  AS cause,
        COUNT(*)                AS accidents
    FROM collisions AS c
    JOIN case_ids  AS ci
          ON ci.case_id = c.case_id
    WHERE c."pcf_violation_category" IS NOT NULL
    GROUP BY ci.db_year, c."pcf_violation_category"
),
ranked_causes AS (                     -- rank causes within each year
    SELECT
        year,
        cause,
        accidents,
        DENSE_RANK() OVER (PARTITION BY year
                           ORDER BY accidents DESC) AS rk
    FROM yearly_cause_counts
),
top_two_per_year AS (                  -- keep only the two most frequent causes per year
    SELECT
        year,
        cause
    FROM ranked_causes
    WHERE rk <= 2
),
year_cause_pairs AS (                  -- build an order-independent pair key per year
    SELECT
        year,
        COUNT(*)                                   AS n_causes,
        MIN(cause) || '|' || MAX(cause) AS cause_pair
    FROM top_two_per_year
    GROUP BY year
    HAVING COUNT(*) = 2                           -- ensure the year actually has two causes
),
pair_usage AS (                        -- how many years share the same top-two pair
    SELECT
        cause_pair,
        COUNT(*) AS pair_years
    FROM year_cause_pairs
    GROUP BY cause_pair
)
SELECT
    ycp.year
FROM year_cause_pairs AS ycp
JOIN pair_usage AS pu
      ON ycp.cause_pair = pu.cause_pair
WHERE pu.pair_years = 1                -- pairs that occur in only one year
ORDER BY ycp.year;