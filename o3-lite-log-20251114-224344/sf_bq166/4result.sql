/*---------------------------------------------------------------------------
  Updated final SELECT: add the constant total_ct to the GROUP BY list
---------------------------------------------------------------------------*/
WITH kirc_segments AS (
    SELECT
        "case_barcode",
        "chromosome",
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "project_short_name" = 'TCGA-KIRC'
),
total_cases AS (
    SELECT COUNT(DISTINCT "case_barcode") AS total_ct
    FROM kirc_segments
),
seg_cyto_overlap AS (
    SELECT
        ks."case_barcode",
        cb."chromosome",
        cb."cytoband_name",
        ks."copy_number"
    FROM kirc_segments               AS ks
    JOIN TCGA_MITELMAN.PROD.CYTOBANDS_HG38 AS cb
      ON ks."chromosome" = cb."chromosome"
     AND ks."start_pos"  <= cb."hg38_stop"
     AND ks."end_pos"    >= cb."hg38_start"
),
max_cn_per_cytoband AS (
    SELECT
        "case_barcode",
        "chromosome",
        "cytoband_name",
        MAX("copy_number") AS max_cn
    FROM seg_cyto_overlap
    GROUP BY
        "case_barcode",
        "chromosome",
        "cytoband_name"
),
classified AS (
    SELECT
        "case_barcode",
        "chromosome",
        "cytoband_name",
        CASE
            WHEN max_cn > 3 THEN 'AMPLIFICATION'
            WHEN max_cn = 3 THEN 'GAIN'
            WHEN max_cn = 0 THEN 'HOMOZYGOUS_DELETION'
            WHEN max_cn = 1 THEN 'HETEROZYGOUS_DELETION'
            WHEN max_cn = 2 THEN 'NORMAL'
            ELSE 'OTHER'
        END AS subtype
    FROM max_cn_per_cytoband
),
freq_by_subtype AS (
    SELECT
        "chromosome",
        "cytoband_name",
        subtype,
        COUNT(DISTINCT "case_barcode") AS case_ct
    FROM classified
    GROUP BY
        "chromosome",
        "cytoband_name",
        subtype
)
SELECT
    f."chromosome",
    f."cytoband_name",
    ROUND(100.0 * SUM(CASE WHEN f.subtype = 'AMPLIFICATION'         THEN f.case_ct END) / tc.total_ct, 4) AS "AMPLIFICATION_PCT",
    ROUND(100.0 * SUM(CASE WHEN f.subtype = 'GAIN'                  THEN f.case_ct END) / tc.total_ct, 4) AS "GAIN_PCT",
    ROUND(100.0 * SUM(CASE WHEN f.subtype = 'HOMOZYGOUS_DELETION'   THEN f.case_ct END) / tc.total_ct, 4) AS "HOMOZYGOUS_DEL_PCT",
    ROUND(100.0 * SUM(CASE WHEN f.subtype = 'HETEROZYGOUS_DELETION' THEN f.case_ct END) / tc.total_ct, 4) AS "HETEROZYGOUS_DEL_PCT",
    ROUND(100.0 * SUM(CASE WHEN f.subtype = 'NORMAL'                THEN f.case_ct END) / tc.total_ct, 4) AS "NORMAL_PCT"
FROM freq_by_subtype AS f
CROSS JOIN total_cases AS tc
GROUP BY
    f."chromosome",
    f."cytoband_name",
    tc.total_ct
ORDER BY
    f."chromosome",
    f."cytoband_name";