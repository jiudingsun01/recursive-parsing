/* ----------------------------------------------------------------------
   Copy-Number–Variation (CNV) frequencies per cytoband for TCGA-BRCA
   (Release 23 allelic segments, hg38 coordinates)
------------------------------------------------------------------------ */
WITH
/* 1.  All BRCA allelic copy-number segments (release 23) */
"BRCA_SEGMENTS" AS (
    SELECT
        "case_barcode",
        "chromosome",
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED."COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23"
    WHERE "project_short_name" = 'TCGA-BRCA'
),

/* 2.  hg38 cytoband definitions                                      */
"CYTOBANDS" AS (
    SELECT
        "chromosome",
        "cytoband_name",
        "hg38_start",
        "hg38_stop"
    FROM TCGA_MITELMAN.PROD."CYTOBANDS_HG38"
),

/* 3.  Total number of BRCA cases                                     */
"TOTAL_CASES" AS (
    SELECT COUNT(DISTINCT "case_barcode") AS "n_cases"
    FROM "BRCA_SEGMENTS"
),

/* 4.  Overlap-weighted copy number for every (case, cytoband) pair   */
"BAND_CASE_WEIGHTED" AS (
    SELECT
        b."cytoband_name",
        b."hg38_start",
        b."hg38_stop",
        s."case_barcode",
        /* overlap length                                              */
        SUM(
            (LEAST(s."end_pos", b."hg38_stop")
           -  GREATEST(s."start_pos", b."hg38_start")
            ) * s."copy_number"
        ) /
        SUM(
            LEAST(s."end_pos", b."hg38_stop")
          - GREATEST(s."start_pos", b."hg38_start")
        )                                        AS "weighted_cn"
    FROM "CYTOBANDS" b
    JOIN "BRCA_SEGMENTS" s
      ON b."chromosome" = s."chromosome"
     AND LEAST(s."end_pos", b."hg38_stop")  > GREATEST(s."start_pos", b."hg38_start")   -- ensure overlap
    GROUP BY
        b."cytoband_name",
        b."hg38_start",
        b."hg38_stop",
        s."case_barcode"
),

/* 5.  Rounded copy number & CNV classification                        */
"BAND_CASE_CNV" AS (
    SELECT
        "cytoband_name",
        "hg38_start",
        "hg38_stop",
        "case_barcode",
        ROUND("weighted_cn")                            AS "rounded_cn",
        CASE
            WHEN ROUND("weighted_cn") = 0 THEN 'Homozygous Deletion'
            WHEN ROUND("weighted_cn") = 1 THEN 'Heterozygous Deletion'
            WHEN ROUND("weighted_cn") = 2 THEN 'Normal Diploid'
            WHEN ROUND("weighted_cn") = 3 THEN 'Gain'
            WHEN ROUND("weighted_cn")  > 3 THEN 'Amplification'
            ELSE 'Unknown'
        END                                             AS "cnv_type"
    FROM "BAND_CASE_WEIGHTED"
),

/* 6.  Counts of each CNV class per cytoband                           */
"BAND_CNV_COUNTS" AS (
    SELECT
        "cytoband_name",
        "hg38_start",
        "hg38_stop",
        SUM(CASE WHEN "cnv_type" = 'Homozygous Deletion'   THEN 1 ELSE 0 END) AS "homo_del_cnt",
        SUM(CASE WHEN "cnv_type" = 'Heterozygous Deletion' THEN 1 ELSE 0 END) AS "hetero_del_cnt",
        SUM(CASE WHEN "cnv_type" = 'Normal Diploid'       THEN 1 ELSE 0 END) AS "diploid_cnt",
        SUM(CASE WHEN "cnv_type" = 'Gain'                 THEN 1 ELSE 0 END) AS "gain_cnt",
        SUM(CASE WHEN "cnv_type" = 'Amplification'        THEN 1 ELSE 0 END) AS "amp_cnt"
    FROM "BAND_CASE_CNV"
    GROUP BY
        "cytoband_name",
        "hg38_start",
        "hg38_stop"
)

/* --------------------------------------------------------------------
   7.  Final percentage table (frequencies rounded to two decimals)
--------------------------------------------------------------------- */
SELECT
    b."cytoband_name",
    b."hg38_start",
    b."hg38_stop",
    ROUND(100.0 * COALESCE(c."homo_del_cnt",  0) / t."n_cases", 2) AS "homozygous_deletion_pct",
    ROUND(100.0 * COALESCE(c."hetero_del_cnt",0) / t."n_cases", 2) AS "heterozygous_deletion_pct",
    ROUND(100.0 * COALESCE(c."diploid_cnt",   0) / t."n_cases", 2) AS "normal_diploid_pct",
    ROUND(100.0 * COALESCE(c."gain_cnt",      0) / t."n_cases", 2) AS "gain_pct",
    ROUND(100.0 * COALESCE(c."amp_cnt",       0) / t."n_cases", 2) AS "amplification_pct"
FROM "CYTOBANDS" b
LEFT JOIN "BAND_CNV_COUNTS" c
       ON b."cytoband_name" = c."cytoband_name"
      AND b."hg38_start"    = c."hg38_start"
      AND b."hg38_stop"     = c."hg38_stop"
CROSS JOIN "TOTAL_CASES" t
ORDER BY
    b."chromosome",
    b."hg38_start";