/*  -------------------------------------------------------------
    Copy-Number-Variation (CNV) spectrum per cytoband for TCGA-BRCA
    ‑ Release 23, allelic copy-number segments (hg38 coordinates)
   ------------------------------------------------------------- */

WITH
/* 1.  All BRCA cases present in Release-23 allelic CNV table         */
brca_cases AS (
    SELECT DISTINCT "case_barcode"
    FROM   TCGA_MITELMAN.TCGA_VERSIONED."COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23"
    WHERE  "project_short_name" = 'TCGA-BRCA'
),
/* 2.  Total number of BRCA cases (denominator for % computations)    */
total_cases AS (
    SELECT COUNT(*) AS total_cnt FROM brca_cases
),

/* 3.  BRCA copy-number segments                                      */
seg AS (
    SELECT  "case_barcode",
            "chromosome",
            "start_pos",
            "end_pos",
            "copy_number"
    FROM    TCGA_MITELMAN.TCGA_VERSIONED."COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23"
    WHERE   "project_short_name" = 'TCGA-BRCA'
),

/* 4.  Cytoband definitions (hg38)                                    */
bands AS (
    SELECT  "chromosome",
            "cytoband_name",
            "hg38_start",
            "hg38_stop"
    FROM    TCGA_MITELMAN.PROD."CYTOBANDS_HG38"
),

/* 5.  Intersect segments with cytobands and compute base-pair overlap */
overlaps AS (
    SELECT
        b."cytoband_name",
        b."chromosome",
        b."hg38_start",
        b."hg38_stop",
        s."case_barcode",
        /* intersection length (≥1 when regions overlap) */
        LEAST(s."end_pos", b."hg38_stop")
        - GREATEST(s."start_pos", b."hg38_start") + 1          AS overlap_len,
        s."copy_number"
    FROM   seg  s
    JOIN   bands b
           ON  b."chromosome" = s."chromosome"
           AND LEAST(s."end_pos", b."hg38_stop") >= GREATEST(s."start_pos", b."hg38_start")
),

/* 6.  Overlap-weighted average copy number per (cytoband, case)      */
weighted_cn AS (
    SELECT
        "cytoband_name",
        "chromosome",
        "hg38_start",
        "hg38_stop",
        "case_barcode",
        ROUND( SUM(overlap_len * "copy_number")
               / NULLIF(SUM(overlap_len),0) )                  AS rounded_cn
    FROM   overlaps
    GROUP  BY
        "cytoband_name",
        "chromosome",
        "hg38_start",
        "hg38_stop",
        "case_barcode"
),

/* 7.  Map rounded copy number to CNV categories                      */
typed_cn AS (
    SELECT
        *,
        CASE
            WHEN rounded_cn = 0 THEN 'Homozygous Deletion'
            WHEN rounded_cn = 1 THEN 'Heterozygous Deletion'
            WHEN rounded_cn = 2 THEN 'Normal Diploid'
            WHEN rounded_cn = 3 THEN 'Gain'
            WHEN rounded_cn > 3 THEN 'Amplification'
            ELSE 'Other'
        END AS cnv_type
    FROM   weighted_cn
),

/* 8.  Count cases per CNV type for every cytoband                    */
cnt_per_cytoband AS (
    SELECT
        "cytoband_name",
        SUM(CASE WHEN cnv_type = 'Homozygous Deletion'  THEN 1 ELSE 0 END) AS homdel_cnt,
        SUM(CASE WHEN cnv_type = 'Heterozygous Deletion' THEN 1 ELSE 0 END) AS hetdel_cnt,
        SUM(CASE WHEN cnv_type = 'Normal Diploid'       THEN 1 ELSE 0 END) AS diploid_cnt,
        SUM(CASE WHEN cnv_type = 'Gain'                 THEN 1 ELSE 0 END) AS gain_cnt,
        SUM(CASE WHEN cnv_type = 'Amplification'        THEN 1 ELSE 0 END) AS amp_cnt
    FROM   typed_cn
    GROUP  BY "cytoband_name"
)

/* 9.  Final report: frequencies (%) of CNV classes per cytoband      */
SELECT
    b."chromosome",
    b."cytoband_name",
    b."hg38_start"                               AS "cytoband_start",
    b."hg38_stop"                                AS "cytoband_end",
    ROUND(100.0 * COALESCE(c.homdel_cnt,0) / t.total_cnt, 2) AS "homozygous_deletion_pct",
    ROUND(100.0 * COALESCE(c.hetdel_cnt,0)  / t.total_cnt, 2) AS "heterozygous_deletion_pct",
    ROUND(100.0 * COALESCE(c.diploid_cnt,0) / t.total_cnt, 2) AS "normal_diploid_pct",
    ROUND(100.0 * COALESCE(c.gain_cnt,0)    / t.total_cnt, 2) AS "gain_pct",
    ROUND(100.0 * COALESCE(c.amp_cnt,0)     / t.total_cnt, 2) AS "amplification_pct"
FROM   bands b
LEFT JOIN cnt_per_cytoband c
       ON c."cytoband_name" = b."cytoband_name"
CROSS JOIN total_cases t
ORDER BY
    b."chromosome",
    b."hg38_start";