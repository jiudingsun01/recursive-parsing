WITH base_stats AS (
    SELECT
        "reference_bases"                    AS "reference_bases",
        MIN("start_position")                AS "min_start_position",
        MAX("start_position")                AS "max_start_position",
        COUNT(*)                             AS "variant_count"
    FROM HUMAN_GENOME_VARIANTS.HUMAN_GENOME_VARIANTS._1000_GENOMES_PHASE_3_OPTIMIZED_SCHEMA_VARIANTS_20150220
    WHERE "partition_date_please_ignore" = '2015-02-20'
      AND "reference_bases" IN ('AT', 'TA')
    GROUP BY "reference_bases"
), total AS (
    SELECT SUM("variant_count") AS "total_variants"
    FROM base_stats
)
SELECT
    bs."reference_bases",
    bs."min_start_position",
    bs."max_start_position",
    ROUND(bs."variant_count" / t."total_variants", 4) AS "proportion"
FROM base_stats bs
CROSS JOIN total t
ORDER BY bs."reference_bases";