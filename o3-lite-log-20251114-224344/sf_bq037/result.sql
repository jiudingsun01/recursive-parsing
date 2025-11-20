WITH filtered AS (
    SELECT
        "reference_bases",
        "start_position"
    FROM HUMAN_GENOME_VARIANTS.HUMAN_GENOME_VARIANTS."_1000_GENOMES_PHASE_3_OPTIMIZED_SCHEMA_VARIANTS_20150220"
    WHERE "partition_date_please_ignore" = '2015-02-20'
      AND "reference_bases" IN ('AT', 'TA')
),
summary AS (
    SELECT
        "reference_bases",
        MIN("start_position") AS min_start_position,
        MAX("start_position") AS max_start_position,
        COUNT(*)             AS base_count
    FROM filtered
    GROUP BY "reference_bases"
),
tot AS (
    SELECT SUM(base_count) AS total_count
    FROM summary
)
SELECT
    s."reference_bases",
    s.min_start_position,
    s.max_start_position,
    ROUND(s.base_count::FLOAT / t.total_count, 4) AS proportion
FROM summary s
CROSS JOIN tot t
ORDER BY s."reference_bases";