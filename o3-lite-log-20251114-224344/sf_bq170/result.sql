/*=====================================================================
   Copy-number–variation (CNV) landscape for TCGA-BRCA (GDC Release 23)
=====================================================================*/
WITH
/* 1)  TCGA-BRCA allele-specific copy-number segments (Release 23) */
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

/* 2)  hg38 cytoband coordinates */
cytobands AS (
    SELECT
        "chromosome",
        "hg38_start",
        "hg38_stop",
        "cytoband_name"
    FROM TCGA_MITELMAN.PROD."CYTOBANDS_HG38"
),

/* 3)  Segment–cytoband overlaps */
overlaps AS (
    SELECT
        cb."cytoband_name",
        cb."chromosome",
        cb."hg38_start",
        cb."hg38_stop",
        bs."case_barcode",
        GREATEST(cb."hg38_start", bs."start_pos") AS ov_start,
        LEAST(cb."hg38_stop",  bs."end_pos")      AS ov_end,
        bs."copy_number"
    FROM cytobands cb
    JOIN brca_segments bs
      ON cb."chromosome" = bs."chromosome"
     AND bs."end_pos"   >= cb."hg38_start"
     AND bs."start_pos" <= cb."hg38_stop"
),

/* 4)  Keep true overlaps, compute length */
overlap_lengths AS (
    SELECT
        "cytoband_name",
        "chromosome",
        "hg38_start",
        "hg38_stop",
        "case_barcode",
        "copy_number",
        GREATEST(0, ov_end - ov_start + 1) AS overlap_len
    FROM overlaps
    WHERE ov_end >= ov_start
),

/* 5)  Weighted average copy number per (case, cytoband) */
weighted_cn AS (
    SELECT
        "cytoband_name",
        "chromosome",
        "hg38_start",
        "hg38_stop",
        "case_barcode",
        ROUND(
            SUM("copy_number" * overlap_len) / NULLIF(SUM(overlap_len), 0),
        0) AS rounded_cn
    FROM overlap_lengths
    GROUP BY
        "cytoband_name",
        "chromosome",
        "hg38_start",
        "hg38_stop",
        "case_barcode"
),

/* 6)  CNV categorisation */
cnv_calls AS (
    SELECT
        "cytoband_name",
        "chromosome",
        "hg38_start",
        "hg38_stop",
        "case_barcode",
        CASE
            WHEN rounded_cn = 0 THEN 'Homozygous Deletion'
            WHEN rounded_cn = 1 THEN 'Heterozygous Deletion'
            WHEN rounded_cn = 2 THEN 'Diploid'
            WHEN rounded_cn = 3 THEN 'Gain'
            WHEN rounded_cn >= 4 THEN 'Amplification'
            ELSE 'Other'
        END AS cnv_type
    FROM weighted_cn
),

/* 7)  Counts per cytoband & CNV type */
counts AS (
    SELECT
        "cytoband_name",
        "chromosome",
        "hg38_start",
        "hg38_stop",
        cnv_type,
        COUNT(DISTINCT "case_barcode") AS case_cnt
    FROM cnv_calls
    GROUP BY
        "cytoband_name",
        "chromosome",
        "hg38_start",
        "hg38_stop",
        cnv_type
),

/* 8)  Total number of BRCA cases */
total_cases AS (
    SELECT COUNT(DISTINCT "case_barcode") AS n_cases
    FROM brca_segments
)

/* 9)  Final frequency table */
SELECT
    c."cytoband_name",
    c."chromosome",
    c."hg38_start",
    c."hg38_stop",
    ROUND(100 * SUM(CASE WHEN c.cnv_type = 'Homozygous Deletion'  THEN c.case_cnt ELSE 0 END) / t.n_cases, 2) AS "homozygous_deletion_pct",
    ROUND(100 * SUM(CASE WHEN c.cnv_type = 'Heterozygous Deletion' THEN c.case_cnt ELSE 0 END) / t.n_cases, 2) AS "heterozygous_deletion_pct",
    ROUND(100 * SUM(CASE WHEN c.cnv_type = 'Diploid'               THEN c.case_cnt ELSE 0 END) / t.n_cases, 2) AS "diploid_pct",
    ROUND(100 * SUM(CASE WHEN c.cnv_type = 'Gain'                  THEN c.case_cnt ELSE 0 END) / t.n_cases, 2) AS "gain_pct",
    ROUND(100 * SUM(CASE WHEN c.cnv_type = 'Amplification'         THEN c.case_cnt ELSE 0 END) / t.n_cases, 2) AS "amplification_pct"
FROM counts c
CROSS JOIN total_cases t
GROUP BY
    c."cytoband_name",
    c."chromosome",
    c."hg38_start",
    c."hg38_stop",
    t.n_cases
ORDER BY
    c."chromosome",
    c."hg38_start",
    c."hg38_stop";