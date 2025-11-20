WITH base_data AS (   
    SELECT 
        "reference_bases",
        "start_position"
    FROM HUMAN_GENOME_VARIANTS.HUMAN_GENOME_VARIANTS."_1000_GENOMES_PHASE_3_OPTIMIZED_SCHEMA_VARIANTS_20150220"
    WHERE "reference_bases" IN ('AT','TA')
),
stats AS (   -- add per-reference base statistics
    SELECT
        "reference_bases",
        "start_position",
        MIN("start_position") OVER (PARTITION BY "reference_bases") AS min_start,
        MAX("start_position") OVER (PARTITION BY "reference_bases") AS max_start,
        COUNT(*)  OVER (PARTITION BY "reference_bases")             AS total_cnt
    FROM base_data
)
SELECT
    "reference_bases"                                                   AS "REFERENCE_BASES",
    MIN(min_start)                                                      AS "MIN_START_POSITION",
    ROUND( SUM(CASE WHEN "start_position" = min_start THEN 1 END) 
           / MIN(total_cnt)::FLOAT , 4)                                 AS "PROPORTION_OF_MIN",
    MAX(max_start)                                                      AS "MAX_START_POSITION",
    ROUND( SUM(CASE WHEN "start_position" = max_start THEN 1 END)
           / MIN(total_cnt)::FLOAT , 4)                                 AS "PROPORTION_OF_MAX"
FROM stats
GROUP BY
    "reference_bases"
ORDER BY
    "reference_bases";