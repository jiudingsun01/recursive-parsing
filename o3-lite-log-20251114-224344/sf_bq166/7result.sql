/*-----------------------------------------------------------
This query:
  1. Restricts the allelic copy-number segments to TCGA-KIRC.
  2. Overlaps each segment with hg38 cytobands.
  3. Keeps, for every (case, cytoband) pair, the maximal copy-number.
  4. Classifies that maximal value into
        ‑ Amplification  (>3)
        ‑ Gain           (=3)
        ‑ Normal         (=2)
        ‑ Het-del        (=1)
        ‑ Hom-del        (=0)
  5. Counts, for every cytoband, how many distinct cases fall in each class.
  6. Converts those counts to percentages of the total number of distinct
     TCGA-KIRC cases.
  7. Returns the percentages, ordered by chromosome and cytoband.
-----------------------------------------------------------*/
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
    SELECT COUNT(DISTINCT "case_barcode") AS n_cases
    FROM kirc_segments
),

band_overlap AS (
    /* keep only segments that overlap the cytoband */
    SELECT
        ks."case_barcode",
        cb."chromosome",
        cb."cytoband_name",
        ks."copy_number",
        ROW_NUMBER() OVER (
            PARTITION BY ks."case_barcode", cb."cytoband_name"
            ORDER BY ks."copy_number" DESC
        ) AS rn
    FROM kirc_segments  ks
    JOIN TCGA_MITELMAN.PROD.CYTOBANDS_HG38 cb
      ON ks."chromosome" = cb."chromosome"
     AND ks."end_pos"   >= cb."hg38_start"
     AND ks."start_pos" <= cb."hg38_stop"
),

max_cn_per_band AS (
    SELECT
        "case_barcode",
        "chromosome",
        "cytoband_name",
        "copy_number"
    FROM band_overlap
    WHERE rn = 1        -- maximal copy number for that (case, band)
),

classified AS (
    SELECT
        "chromosome",
        "cytoband_name",
        CASE
            WHEN "copy_number" > 3 THEN 'AMPLIFICATION'
            WHEN "copy_number" = 3 THEN 'GAIN'
            WHEN "copy_number" = 2 THEN 'NORMAL'
            WHEN "copy_number" = 1 THEN 'HET_DEL'
            WHEN "copy_number" = 0 THEN 'HOM_DEL'
            ELSE 'OTHER'
        END AS category
    FROM max_cn_per_band
),

freq_per_band AS (
    SELECT
        "chromosome",
        "cytoband_name",
        SUM(CASE WHEN category = 'AMPLIFICATION' THEN 1 ELSE 0 END) AS amp_cnt,
        SUM(CASE WHEN category = 'GAIN'          THEN 1 ELSE 0 END) AS gain_cnt,
        SUM(CASE WHEN category = 'HOM_DEL'       THEN 1 ELSE 0 END) AS homdel_cnt,
        SUM(CASE WHEN category = 'HET_DEL'       THEN 1 ELSE 0 END) AS hetdel_cnt,
        SUM(CASE WHEN category = 'NORMAL'        THEN 1 ELSE 0 END) AS normal_cnt
    FROM classified
    GROUP BY "chromosome", "cytoband_name"
),

result AS (
    SELECT
        fb."chromosome",
        fb."cytoband_name",
        ROUND(fb.amp_cnt    * 100.0 / tc.n_cases, 4) AS amplification_pct,
        ROUND(fb.gain_cnt   * 100.0 / tc.n_cases, 4) AS gain_pct,
        ROUND(fb.homdel_cnt * 100.0 / tc.n_cases, 4) AS homozygous_deletion_pct,
        ROUND(fb.hetdel_cnt * 100.0 / tc.n_cases, 4) AS heterozygous_deletion_pct,
        ROUND(fb.normal_cnt * 100.0 / tc.n_cases, 4) AS normal_pct
    FROM freq_per_band fb
    CROSS JOIN total_cases tc   -- to obtain the denominator for percentages
)

SELECT *
FROM result
ORDER BY
      "chromosome",
      "cytoband_name";