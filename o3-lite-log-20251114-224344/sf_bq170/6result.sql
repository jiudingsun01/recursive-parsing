WITH
/* 1.  All BRCA copy-number segments (GDC Release 23, hg38) */
brca_segments AS (
    SELECT
        "case_barcode",
        "chromosome",
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED."COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23"
    WHERE "project_short_name" = 'TCGA-BRCA'
),

/* 2.  Cytoband genomic coordinates (hg38) */
cytobands AS (
    SELECT
        "cytoband_name"  AS "cb_name",
        "chromosome"     AS "cb_chr",
        "hg38_start"     AS "cb_start",
        "hg38_stop"      AS "cb_stop"
    FROM TCGA_MITELMAN.PROD."CYTOBANDS_HG38"
),

/* 3.  Total number of distinct BRCA cases */
total_cases AS (
    SELECT COUNT(DISTINCT "case_barcode") AS "n_cases"
    FROM brca_segments
),

/* 4.  Overlap-weighted copy number for every (case, cytoband) pair */
case_band_overlap AS (
    SELECT
        cb."cb_name",
        cb."cb_start",
        cb."cb_stop",
        bs."case_barcode",
        SUM(
            GREATEST(
                0,
                LEAST(bs."end_pos", cb."cb_stop") - GREATEST(bs."start_pos", cb."cb_start") + 1
            ) * bs."copy_number"
        ) AS "weighted_cn_sum",
        SUM(
            GREATEST(
                0,
                LEAST(bs."end_pos", cb."cb_stop") - GREATEST(bs."start_pos", cb."cb_start") + 1
            )
        ) AS "overlap_len"
    FROM cytobands cb
    JOIN brca_segments bs
      ON cb."cb_chr" = bs."chromosome"
     AND bs."start_pos" <= cb."cb_stop"
     AND bs."end_pos"   >= cb."cb_start"
    GROUP BY
        cb."cb_name",
        cb."cb_start",
        cb."cb_stop",
        bs."case_barcode"
),

/* 5.  Round weighted CN and classify CNV type */
case_band_cnv AS (
    SELECT
        "cb_name",
        "cb_start",
        "cb_stop",
        "case_barcode",
        ROUND("weighted_cn_sum" / NULLIF("overlap_len",0)) AS "rounded_cn",
        CASE
            WHEN ROUND("weighted_cn_sum" / NULLIF("overlap_len",0)) = 0 THEN 'Homozygous Deletion'
            WHEN ROUND("weighted_cn_sum" / NULLIF("overlap_len",0)) = 1 THEN 'Heterozygous Deletion'
            WHEN ROUND("weighted_cn_sum" / NULLIF("overlap_len",0)) = 2 THEN 'Normal Diploid'
            WHEN ROUND("weighted_cn_sum" / NULLIF("overlap_len",0)) = 3 THEN 'Gain'
            WHEN ROUND("weighted_cn_sum" / NULLIF("overlap_len",0)) >= 4 THEN 'Amplification'
            ELSE 'Other'
        END AS "cnv_type"
    FROM case_band_overlap
    WHERE "overlap_len" > 0
),

/* 6.  Aggregate CNV type counts per cytoband */
band_cnv_counts AS (
    SELECT
        "cb_name"  AS "cytoband_name",
        "cb_start" AS "hg38_start",
        "cb_stop"  AS "hg38_stop",
        SUM(CASE WHEN "cnv_type" = 'Homozygous Deletion'  THEN 1 ELSE 0 END) AS "homo_del_cnt",
        SUM(CASE WHEN "cnv_type" = 'Heterozygous Deletion' THEN 1 ELSE 0 END) AS "het_del_cnt",
        SUM(CASE WHEN "cnv_type" = 'Normal Diploid'       THEN 1 ELSE 0 END) AS "diploid_cnt",
        SUM(CASE WHEN "cnv_type" = 'Gain'                 THEN 1 ELSE 0 END) AS "gain_cnt",
        SUM(CASE WHEN "cnv_type" = 'Amplification'        THEN 1 ELSE 0 END) AS "amp_cnt"
    FROM case_band_cnv
    GROUP BY
        "cb_name",
        "cb_start",
        "cb_stop"
)

/* 7.  Final percentages per cytoband */
SELECT
    b."cytoband_name",
    b."hg38_start",
    b."hg38_stop",
    ROUND(100.0 * b."homo_del_cnt" / t."n_cases", 2) AS homozygous_deletion_pct,
    ROUND(100.0 * b."het_del_cnt"  / t."n_cases", 2) AS heterozygous_deletion_pct,
    ROUND(100.0 * b."diploid_cnt"  / t."n_cases", 2) AS normal_diploid_pct,
    ROUND(100.0 * b."gain_cnt"     / t."n_cases", 2) AS gain_pct,
    ROUND(100.0 * b."amp_cnt"      / t."n_cases", 2) AS amplification_pct
FROM band_cnv_counts b
CROSS JOIN total_cases t
ORDER BY b."cytoband_name";