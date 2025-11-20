WITH cytoband_15q11 AS (
    SELECT 
        MIN("hg38_start") AS region_start,
        MAX("hg38_stop")  AS region_stop
    FROM TCGA_MITELMAN.PROD.CYTOBANDS_HG38
    WHERE "chromosome" = 'chr15'
      AND "cytoband_name" LIKE '15q11%'          -- 15q11, 15q11.1, 15q11.2, etc.
),
laml_segments AS (
    SELECT
        "case_barcode",
        "start_pos",
        "end_pos",
        "segment_mean",
        2 * POWER(2, "segment_mean") AS seg_cn    -- convert log2(CN/2) to absolute CN
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_MASKED_HG38_GDC_R14
    WHERE "project_short_name" = 'TCGA-LAML'
      AND "chromosome" = '15'
),
segment_overlap AS (
    SELECT
        s."case_barcode",
        GREATEST(s."start_pos", c.region_start) AS ov_start,
        LEAST(s."end_pos",      c.region_stop)  AS ov_end,
        s.seg_cn
    FROM laml_segments s
    CROSS JOIN cytoband_15q11 c
    WHERE s."end_pos"   >= c.region_start
      AND s."start_pos" <= c.region_stop
),
weighted_avg AS (
    SELECT
        "case_barcode",
        SUM((ov_end - ov_start + 1) * seg_cn) / SUM(ov_end - ov_start + 1) AS weighted_avg_cn
    FROM segment_overlap
    GROUP BY "case_barcode"
)
SELECT
    "case_barcode",
    ROUND(weighted_avg_cn, 4) AS weighted_avg_copy_number
FROM weighted_avg
ORDER BY weighted_avg_copy_number DESC;