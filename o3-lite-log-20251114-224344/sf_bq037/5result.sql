WITH filtered AS (
    SELECT
        "reference_bases",
        "start_position"
    FROM HUMAN_GENOME_VARIANTS.HUMAN_GENOME_VARIANTS._1000_GENOMES_PHASE_3_OPTIMIZED_SCHEMA_VARIANTS_20150220
    WHERE "partition_date_please_ignore" = '2015-02-20'
      AND "reference_bases" IN ('AT', 'TA')
),
agg AS (
    SELECT
        "reference_bases",
        MIN("start_position") AS min_start_position,
        MAX("start_position") AS max_start_position,
        COUNT(*)              AS total_count
    FROM filtered
    GROUP BY "reference_bases"
),
counts AS (
    SELECT
        a."reference_bases",
        a.min_start_position,
        a.max_start_position,
        a.total_count,
        SUM(CASE WHEN f."start_position" = a.min_start_position THEN 1 ELSE 0 END) AS count_min,
        SUM(CASE WHEN f."start_position" = a.max_start_position THEN 1 ELSE 0 END) AS count_max
    FROM filtered f
    JOIN agg a
      ON f."reference_bases" = a."reference_bases"
    GROUP BY
        a."reference_bases",
        a.min_start_position,
        a.max_start_position,
        a.total_count
)
SELECT
    "reference_bases",
    min_start_position,
    max_start_position,
    ROUND(count_min / total_count, 4) AS proportion_min,
    ROUND(count_max / total_count, 4) AS proportion_max
FROM counts
ORDER BY "reference_bases";