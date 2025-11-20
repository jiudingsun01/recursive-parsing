/* --------------------------------------------------------------
   Cytoband-level CNV landscape for TCGA-BRCA (Release 23, hg38)
---------------------------------------------------------------- */
WITH
/* 1.  Allelic copy-number segments for BRCA cases (Release 23) */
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

/* 2.  Total number of unique BRCA cases                          */
n_cases_tbl AS (
    SELECT COUNT(DISTINCT "case_barcode") AS n_cases
    FROM brca_segments
),

/* 3.  Cytoband coordinates (hg38)                                */
cytobands AS (
    SELECT
        "chromosome",
        "cytoband_name",
        "hg38_start",
        "hg38_stop"
    FROM TCGA_MITELMAN.PROD."CYTOBANDS_HG38"
),

/* 4.  Overlap-weighted copy number for every (case, cytoband)    */
band_case_cn AS (
    SELECT
        cb."cytoband_name"                                     AS cytoband_name,
        cb."hg38_start"                                        AS hg38_start,
        cb."hg38_stop"                                         AS hg38_stop,
        s."case_barcode"                                       AS case_barcode,
        /* overlap in base pairs */
        SUM(
            LEAST(s."end_pos",  cb."hg38_stop")
            - GREATEST(s."start_pos", cb."hg38_start") + 1
        )                                                      AS overlap_bp,
        /* weighted copy-number sum */
        SUM(
            (LEAST(s."end_pos",  cb."hg38_stop")
             - GREATEST(s."start_pos", cb."hg38_start") + 1)
            * s."copy_number"
        )                                                      AS wt_cn_sum
    FROM cytobands cb
    JOIN brca_segments s
      ON cb."chromosome" = s."chromosome"
     AND s."start_pos"  <= cb."hg38_stop"
     AND s."end_pos"    >= cb."hg38_start"      -- ensure positive overlap
    GROUP BY
        cb."cytoband_name",
        cb."hg38_start",
        cb."hg38_stop",
        s."case_barcode"
),

/* 5.  Rounded copy number & CNV type per (case, cytoband)        */
band_case_type AS (
    SELECT
        cytoband_name,
        hg38_start,
        hg38_stop,
        case_barcode,
        ROUND(wt_cn_sum / NULLIF(overlap_bp, 0))               AS rounded_cn,
        CASE
            WHEN ROUND(wt_cn_sum / NULLIF(overlap_bp, 0)) = 0 THEN 'Homozygous Deletion'
            WHEN ROUND(wt_cn_sum / NULLIF(overlap_bp, 0)) = 1 THEN 'Heterozygous Deletion'
            WHEN ROUND(wt_cn_sum / NULLIF(overlap_bp, 0)) = 2 THEN 'Diploid'
            WHEN ROUND(wt_cn_sum / NULLIF(overlap_bp, 0)) = 3 THEN 'Gain'
            WHEN ROUND(wt_cn_sum / NULLIF(overlap_bp, 0)) >  3 THEN 'Amplification'
        END                                                   AS cnv_type
    FROM band_case_cn
    WHERE overlap_bp > 0
),

/* 6.  Counts of cases per CNV category for each cytoband         */
band_type_counts AS (
    SELECT
        cytoband_name,
        hg38_start,
        hg38_stop,
        COUNT_IF(cnv_type = 'Homozygous Deletion')   AS homo_del_cnt,
        COUNT_IF(cnv_type = 'Heterozygous Deletion') AS hetero_del_cnt,
        COUNT_IF(cnv_type = 'Diploid')               AS diploid_cnt,
        COUNT_IF(cnv_type = 'Gain')                  AS gain_cnt,
        COUNT_IF(cnv_type = 'Amplification')         AS amp_cnt
    FROM band_case_type
    GROUP BY
        cytoband_name,
        hg38_start,
        hg38_stop
)

/* 7.  Convert counts to percentages (two decimal places)         */
SELECT
    btc.cytoband_name,
    btc.hg38_start,
    btc.hg38_stop,
    ROUND(btc.homo_del_cnt  * 100.0 / nc.n_cases, 2) AS homozygous_deletion_pct,
    ROUND(btc.hetero_del_cnt* 100.0 / nc.n_cases, 2) AS heterozygous_deletion_pct,
    ROUND(btc.diploid_cnt   * 100.0 / nc.n_cases, 2) AS diploid_pct,
    ROUND(btc.gain_cnt      * 100.0 / nc.n_cases, 2) AS gain_pct,
    ROUND(btc.amp_cnt       * 100.0 / nc.n_cases, 2) AS amplification_pct
FROM band_type_counts btc
CROSS JOIN n_cases_tbl nc
ORDER BY btc.cytoband_name;