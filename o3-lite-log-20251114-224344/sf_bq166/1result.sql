WITH kirc_segments AS (
    SELECT
        "chromosome",
        "start_pos",
        "end_pos",
        "copy_number",
        "case_barcode"
    FROM TCGA_MITELMAN.TCGA_VERSIONED."COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23"
    WHERE "project_short_name" = 'TCGA-KIRC'
),
total_cases AS (
    SELECT COUNT(DISTINCT "case_barcode") AS n_cases
    FROM kirc_segments
),
segment_cytoband AS (
    SELECT
        cb."chromosome",
        cb."cytoband_name",
        ks."case_barcode",
        ks."copy_number"
    FROM kirc_segments ks
    JOIN TCGA_MITELMAN.PROD."CYTOBANDS_HG38" cb
      ON ks."chromosome" = cb."chromosome"
     AND ks."start_pos" <= cb."hg38_stop"
     AND ks."end_pos"   >= cb."hg38_start"
),
max_cn_per_cytoband AS (
    SELECT
        "chromosome",
        "cytoband_name",
        "case_barcode",
        MAX("copy_number") AS max_cn
    FROM segment_cytoband
    GROUP BY
        "chromosome",
        "cytoband_name",
        "case_barcode"
),
classified AS (
    SELECT
        "chromosome",
        "cytoband_name",
        "case_barcode",
        CASE
            WHEN max_cn > 3 THEN 'amplification'
            WHEN max_cn = 3 THEN 'gain'
            WHEN max_cn = 2 THEN 'normal'
            WHEN max_cn = 1 THEN 'heterozygous_deletion'
            WHEN max_cn = 0 THEN 'homozygous_deletion'
            ELSE 'other'
        END AS cn_class
    FROM max_cn_per_cytoband
)
SELECT
    c."chromosome",
    c."cytoband_name",
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN cn_class = 'amplification' THEN "case_barcode" END)
        / tc.n_cases, 4) AS amplification_pct,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN cn_class = 'gain' THEN "case_barcode" END)
        / tc.n_cases, 4) AS gain_pct,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN cn_class = 'homozygous_deletion' THEN "case_barcode" END)
        / tc.n_cases, 4) AS homozygous_deletion_pct,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN cn_class = 'heterozygous_deletion' THEN "case_barcode" END)
        / tc.n_cases, 4) AS heterozygous_deletion_pct,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN cn_class = 'normal' THEN "case_barcode" END)
        / tc.n_cases, 4) AS normal_pct
FROM classified c
CROSS JOIN total_cases tc
GROUP BY
    c."chromosome",
    c."cytoband_name",
    tc.n_cases
ORDER BY
    c."chromosome",
    c."cytoband_name";