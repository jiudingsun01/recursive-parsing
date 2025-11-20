WITH base_stats AS (
    -- 1.  Aggregate basic statistics per reference base
    SELECT
        "reference_bases",
        MIN("start_position")  AS min_start_position,
        MAX("start_position")  AS max_start_position,
        COUNT(*)               AS total_cnt
    FROM HUMAN_GENOME_VARIANTS.HUMAN_GENOME_VARIANTS."_1000_GENOMES_PHASE_3_OPTIMIZED_SCHEMA_VARIANTS_20150220"
    WHERE "partition_date_please_ignore" = '2015-02-20'
      AND "reference_bases" IN ('AT', 'TA')
    GROUP BY "reference_bases"
), base_detail AS (
    -- 2.  Bring in every row for the selected reference bases on the same date
    SELECT
        "reference_bases",
        "start_position"
    FROM HUMAN_GENOME_VARIANTS.HUMAN_GENOME_VARIANTS."_1000_GENOMES_PHASE_3_OPTIMIZED_SCHEMA_VARIANTS_20150220"
    WHERE "partition_date_please_ignore" = '2015-02-20'
      AND "reference_bases" IN ('AT', 'TA')
)
-- 3.  Combine to compute proportions of min/max start positions
SELECT
    s."reference_bases",
    s.min_start_position,
    s.max_start_position,
    ROUND(SUM(IFF(d."start_position" = s.min_start_position, 1, 0)) / s.total_cnt, 4) AS proportion_min,
    ROUND(SUM(IFF(d."start_position" = s.max_start_position, 1, 0)) / s.total_cnt, 4) AS proportion_max
FROM base_stats s
JOIN base_detail d
  ON d."reference_bases" = s."reference_bases"
GROUP BY
    s."reference_bases",
    s.min_start_position,
    s.max_start_position,
    s.total_cnt
ORDER BY
    s."reference_bases";