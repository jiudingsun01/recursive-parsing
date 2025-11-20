WITH bands AS (
    /* Get genomic coordinates for cytoband 15q11 (incl. sub-bands) on chr15 */
    SELECT
        "chromosome",
        "hg38_start"  AS band_start,
        "hg38_stop"   AS band_stop
    FROM TCGA_MITELMAN.PROD.CYTOBANDS_HG38
    WHERE "chromosome" = 'chr15'
      AND "cytoband_name" LIKE '15q11%'
),
segments AS (
    /* Copy-number segments for TCGA-LAML on chr15 (allelic, hg38) */
    SELECT
        "case_barcode",
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "project_short_name" = 'TCGA-LAML'
      AND "chromosome" = 'chr15'
),
overlaps AS (
    /* Intersect segments with 15q11 cytoband coordinates */
    SELECT
        s."case_barcode",
        GREATEST(s."start_pos", b.band_start)            AS ov_start,
        LEAST(s."end_pos",   b.band_stop)               AS ov_end,
        s."copy_number"
    FROM segments s
    JOIN bands b
      ON s."end_pos"   >= b.band_start
     AND s."start_pos" <= b.band_stop
),
weights AS (
    /* Compute overlap length and weighted copy number contribution */
    SELECT
        "case_barcode",
        (ov_end - ov_start + 1)                                   AS overlap_len,
        ("copy_number") * (ov_end - ov_start + 1)                 AS weighted_cn
    FROM overlaps
),
agg AS (
    /* Weighted-average copy number across entire 15q11 cytoband per case */
    SELECT
        "case_barcode",
        SUM(overlap_len)                               AS total_len,
        SUM(weighted_cn) / SUM(overlap_len)            AS weighted_avg_cn
    FROM weights
    GROUP BY "case_barcode"
),
max_val AS (
    /* Identify the maximum weighted average among all cases */
    SELECT MAX(weighted_avg_cn) AS max_avg_cn
    FROM agg
)
SELECT
    a."case_barcode",
    ROUND(a.weighted_avg_cn, 4)  AS weighted_avg_copy_number
FROM agg a, max_val m
WHERE a.weighted_avg_cn = m.max_avg_cn
ORDER BY a."case_barcode";