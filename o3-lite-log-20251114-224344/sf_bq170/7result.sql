/*-----------------------------------------------------------
   CNV frequencies for TCGA-BRCA (Release 23, allelic segments)
   -----------------------------------------------------------
   1.  Grab all BRCA cases in the R23 allelic-segment table.
   2.  Intersect every BRCA segment with every hg38 cytoband.
   3.  Compute the length of the intersection (overlap_len).
   4.  For each (case, cytoband) pair, calculate the
       overlap-weighted average copy number.
   5.  Round to the nearest integer and classify into
       Homozygous Deletion, Heterozygous Deletion, Diploid,
       Gain, or Amplification.
   6.  For each cytoband, count how many cases fall in each
       class and convert to % of ALL BRCA cases.
----------------------------------------------------------------*/

WITH brca_cases AS (          -- all distinct BRCA cases
    SELECT DISTINCT "case_barcode"
    FROM TCGA_MITELMAN.TCGA_VERSIONED."COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23"
    WHERE "project_short_name" = 'TCGA-BRCA'
),
total_cases AS (              -- total number of BRCA cases
    SELECT COUNT(*) AS n_cases
    FROM brca_cases
),

/* Intersection of each cytoband with each segment */
segment_band_overlap AS (
    SELECT
        cb."chromosome",
        cb."cytoband_name",
        cb."hg38_start"               AS band_start,
        cb."hg38_stop"                AS band_stop,
        seg."case_barcode",
        /* Calculate overlap length   */
        GREATEST(
            LEAST(cb."hg38_stop", seg."end_pos")
            - GREATEST(cb."hg38_start", seg."start_pos"),
            0
        )                             AS overlap_len,
        seg."copy_number"
    FROM TCGA_MITELMAN.PROD."CYTOBANDS_HG38"                     cb
    JOIN TCGA_MITELMAN.TCGA_VERSIONED."COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23" seg
      ON  cb."chromosome" = seg."chromosome"
      AND seg."project_short_name" = 'TCGA-BRCA'
      AND seg."end_pos"   >= cb."hg38_start"   -- segment/band overlap test
      AND seg."start_pos" <= cb."hg38_stop"
),

/* Weighted-average copy number for each (case, cytoband) */
weighted_cn AS (
    SELECT
        "chromosome",
        "cytoband_name",
        band_start    AS "hg38_start",
        band_stop     AS "hg38_stop",
        "case_barcode",
        SUM(overlap_len * "copy_number")
        / NULLIF(SUM(overlap_len), 0)          AS avg_copy_number
    FROM segment_band_overlap
    WHERE overlap_len > 0
    GROUP BY
        "chromosome",
        "cytoband_name",
        band_start,
        band_stop,
        "case_barcode"
),

/* Round & classify the copy numbers */
classified AS (
    SELECT
        "chromosome",
        "cytoband_name",
        "hg38_start",
        "hg38_stop",
        "case_barcode",
        ROUND(avg_copy_number)                AS rounded_cn,
        CASE
            WHEN ROUND(avg_copy_number) = 0 THEN 'Homozygous Deletion'
            WHEN ROUND(avg_copy_number) = 1 THEN 'Heterozygous Deletion'
            WHEN ROUND(avg_copy_number) = 2 THEN 'Diploid'
            WHEN ROUND(avg_copy_number) = 3 THEN 'Gain'
            WHEN ROUND(avg_copy_number)  > 3 THEN 'Amplification'
            ELSE 'Other'
        END                                   AS cnv_type
    FROM weighted_cn
)

/* Final frequencies per cytoband (% of all BRCA cases) */
SELECT
    "chromosome",
    "cytoband_name",
    "hg38_start",
    "hg38_stop",
    ROUND(
        100 * COUNT_IF(cnv_type = 'Homozygous Deletion') / tc.n_cases
    , 2)                                      AS homozygous_deletion_pct,
    ROUND(
        100 * COUNT_IF(cnv_type = 'Heterozygous Deletion') / tc.n_cases
    , 2)                                      AS heterozygous_deletion_pct,
    ROUND(
        100 * COUNT_IF(cnv_type = 'Diploid') / tc.n_cases
    , 2)                                      AS diploid_pct,
    ROUND(
        100 * COUNT_IF(cnv_type = 'Gain') / tc.n_cases
    , 2)                                      AS gain_pct,
    ROUND(
        100 * COUNT_IF(cnv_type = 'Amplification') / tc.n_cases
    , 2)                                      AS amplification_pct
FROM classified
CROSS JOIN total_cases tc
GROUP BY
    "chromosome",
    "cytoband_name",
    "hg38_start",
    "hg38_stop",
    tc.n_cases
ORDER BY
    "chromosome",
    "hg38_start";