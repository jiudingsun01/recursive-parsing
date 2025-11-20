WITH band AS (
    /* Genomic coordinates for cytoband 15q11 on chromosome 15 (hg38) */
    SELECT
        MIN("hg38_start") AS "band_start",
        MAX("hg38_stop")  AS "band_stop"
    FROM "TCGA_MITELMAN"."PROD"."CYTOBANDS_HG38"
    WHERE "chromosome" = 'chr15'
      AND "cytoband_name" LIKE '15q11%'
),
segments AS (
    /* TCGA-LAML segments overlapping the 15q11 region */
    SELECT
        s."case_barcode",
        s."copy_number",
        GREATEST(s."start_pos", b."band_start") AS "ov_start",
        LEAST(s."end_pos",     b."band_stop")   AS "ov_end"
    FROM "TCGA_MITELMAN"."TCGA_VERSIONED"."COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23" s
    CROSS JOIN band b
    WHERE s."project_short_name" = 'TCGA-LAML'
      AND s."chromosome" = 'chr15'
      AND s."end_pos"   >= b."band_start"
      AND s."start_pos" <= b."band_stop"
),
weighted AS (
    /* Compute length-weighted copy-number sums per case */
    SELECT
        "case_barcode",
        SUM("copy_number" * ("ov_end" - "ov_start" + 1)) AS "weighted_sum",
        SUM("ov_end" - "ov_start" + 1)                   AS "total_len"
    FROM segments
    WHERE "ov_end" >= "ov_start"
    GROUP BY "case_barcode"
),
averages AS (
    SELECT
        "case_barcode",
        ROUND("weighted_sum" / "total_len", 4) AS "weighted_avg_copy_number"
    FROM weighted
),
max_avg AS (
    SELECT MAX("weighted_avg_copy_number") AS "max_val" FROM averages
)
SELECT
    a."case_barcode",
    a."weighted_avg_copy_number"
FROM averages a
JOIN max_avg m
  ON a."weighted_avg_copy_number" = m."max_val"
ORDER BY a."case_barcode";