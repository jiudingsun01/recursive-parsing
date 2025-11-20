WITH band AS (
    /* 1.  Coordinates for cytoband 15q11 on chr15 (hg38) */
    SELECT 
        "hg38_start"  AS band_start,
        "hg38_stop"   AS band_end
    FROM TCGA_MITELMAN.PROD.CYTOBANDS_HG38
    WHERE "chromosome" = 'chr15'
      AND "cytoband_name" LIKE '15q11%'          -- covers 15q11, 15q11.1, 15q11.2, etc.
), seg AS (
    /* 2.  Copy-number segments for TCGA-LAML on chr15 (hg38, allelic CN data) */
    SELECT
        "case_barcode",
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "project_short_name" = 'TCGA-LAML'
      AND "chromosome"        = 'chr15'
      AND "copy_number" IS NOT NULL
), overlap AS (
    /* 3.  Overlap of each segment with the cytoband region,   
           computing length-weighted copy number */
    SELECT
        s."case_barcode",
        SUM(
            (LEAST(s."end_pos",  b.band_end) 
             - GREATEST(s."start_pos", b.band_start) + 1) * s."copy_number"
        )                                                   AS weighted_sum,
        SUM(
            LEAST(s."end_pos",  b.band_end) 
            - GREATEST(s."start_pos", b.band_start) + 1
        )                                                   AS total_overlap
    FROM seg  s
    JOIN band b
      ON s."end_pos"   >= b.band_start
     AND s."start_pos" <= b.band_end
    GROUP BY s."case_barcode"
)
/* 4.  Weighted-average CN per case; keep only the highest value(s) */
SELECT
    "case_barcode",
    ROUND(weighted_sum / NULLIF(total_overlap, 0), 4) AS weighted_avg_copy_number
FROM overlap
QUALIFY weighted_avg_copy_number = MAX(weighted_avg_copy_number) OVER ()   -- keep top cases
ORDER BY "case_barcode";