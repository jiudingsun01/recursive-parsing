/*---------------------------------------------------------------------------
For every TCGA-BRCA case in Release 23 (allelic copy-number segments) we:
  1. intersect its segments with every hg38 cytoband,
  2. compute an overlap-weighted average copy number per
     (case × cytoband) and round to the nearest integer,
  3. map the rounded value to a CNV class,
  4. aggregate across all BRCA cases to obtain the percentage
     of each CNV class for every cytoband.
---------------------------------------------------------------------------*/

WITH
/* All BRCA segments from the Release 23 allelic CN table */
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

/* hg38 cytoband co-ordinates */
cytobands AS (
  SELECT
      "chromosome",
      "cytoband_name",
      "hg38_start",
      "hg38_stop"
  FROM TCGA_MITELMAN.PROD."CYTOBANDS_HG38"
),

/* Base-pair overlap between every cytoband and every segment */
overlaps AS (
  SELECT
      cb."chromosome",
      cb."cytoband_name",
      cb."hg38_start",
      cb."hg38_stop",
      bs."case_barcode",
      /* overlap length */
      GREATEST(
          0,
          LEAST(bs."end_pos", cb."hg38_stop")
        - GREATEST(bs."start_pos", cb."hg38_start") + 1
      )           AS "overlap_len",
      bs."copy_number"
  FROM cytobands cb
  JOIN brca_segments bs
    ON cb."chromosome" = bs."chromosome"
   AND bs."start_pos" <= cb."hg38_stop"
   AND bs."end_pos"   >= cb."hg38_start"
),

/* Weighted-average copy number per (case × cytoband) */
band_case_cn AS (
  SELECT
      "chromosome",
      "cytoband_name",
      "hg38_start",
      "hg38_stop",
      "case_barcode",
      ROUND(
        SUM("overlap_len" * "copy_number")
        / NULLIF(SUM("overlap_len"), 0)
      ) AS "rounded_cn"
  FROM overlaps
  WHERE "overlap_len" > 0
  GROUP BY
      "chromosome",
      "cytoband_name",
      "hg38_start",
      "hg38_stop",
      "case_barcode"
),

/* Assign CNV class */
band_case_cnv AS (
  SELECT
      *,
      CASE
          WHEN "rounded_cn" = 0 THEN 'Homozygous Deletion'
          WHEN "rounded_cn" = 1 THEN 'Heterozygous Deletion'
          WHEN "rounded_cn" = 2 THEN 'Diploid'
          WHEN "rounded_cn" = 3 THEN 'Gain'
          WHEN "rounded_cn" >= 4 THEN 'Amplification'
          ELSE 'Other'
      END AS "cnv_type"
  FROM band_case_cn
),

/* Total number of BRCA cases */
total_cases AS (
  SELECT COUNT(DISTINCT "case_barcode") AS "n_cases"
  FROM brca_segments
),

/* Count cases per cytoband per CNV class */
freq_counts AS (
  SELECT
      b."chromosome",
      b."cytoband_name",
      b."hg38_start",
      b."hg38_stop",
      SUM(CASE WHEN b."cnv_type" = 'Homozygous Deletion'   THEN 1 ELSE 0 END) AS n_homdel,
      SUM(CASE WHEN b."cnv_type" = 'Heterozygous Deletion' THEN 1 ELSE 0 END) AS n_hetdel,
      SUM(CASE WHEN b."cnv_type" = 'Diploid'               THEN 1 ELSE 0 END) AS n_diploid,
      SUM(CASE WHEN b."cnv_type" = 'Gain'                  THEN 1 ELSE 0 END) AS n_gain,
      SUM(CASE WHEN b."cnv_type" = 'Amplification'         THEN 1 ELSE 0 END) AS n_amp
  FROM band_case_cnv b
  GROUP BY
      b."chromosome",
      b."cytoband_name",
      b."hg38_start",
      b."hg38_stop"
)

/*------------------  Final frequency table per cytoband  -------------------*/
SELECT
    fc."chromosome",
    fc."cytoband_name",
    fc."hg38_start",
    fc."hg38_stop",
    ROUND(100.0 * fc.n_homdel / tc."n_cases", 2) AS "homozygous_deletion_pct",
    ROUND(100.0 * fc.n_hetdel / tc."n_cases", 2) AS "heterozygous_deletion_pct",
    ROUND(100.0 * fc.n_diploid / tc."n_cases", 2) AS "diploid_pct",
    ROUND(100.0 * fc.n_gain   / tc."n_cases", 2) AS "gain_pct",
    ROUND(100.0 * fc.n_amp    / tc."n_cases", 2) AS "amplification_pct"
FROM freq_counts fc
CROSS JOIN total_cases tc
ORDER BY
    fc."chromosome",
    fc."hg38_start";