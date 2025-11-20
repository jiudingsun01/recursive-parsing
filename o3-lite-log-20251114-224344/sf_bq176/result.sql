WITH
/* 1.  Coordinates for cytoband 15q11 on chromosome 15 (include sub-bands such as 15q11.1, 15q11.2, etc.) */
cytoband AS (
    SELECT
        "hg38_start"  AS cb_start,
        "hg38_stop"   AS cb_stop
    FROM TCGA_MITELMAN.PROD.CYTOBANDS_HG38
    WHERE "chromosome" = 'chr15'
      AND "cytoband_name" ILIKE '15q11%'
),

/* 2.  Copy-number segments from TCGA-LAML (allelic) that lie on chromosome 15 */
segments AS (
    SELECT
        "case_barcode",
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "project_short_name" = 'TCGA-LAML'
      AND "chromosome" = 'chr15'
),

/* 3.  Overlap between each segment and the 15q11 cytoband region(s);
        compute weighted sums (weight = length of overlap) */
overlap_stats AS (
    SELECT
        s."case_barcode",
        SUM( (LEAST(s."end_pos", c.cb_stop) - GREATEST(s."start_pos", c.cb_start) + 1) * s."copy_number" ) AS weighted_sum,
        SUM(  LEAST(s."end_pos", c.cb_stop) - GREATEST(s."start_pos", c.cb_start) + 1 )                AS total_overlap
    FROM segments s
    JOIN cytoband c
      ON s."end_pos"   >= c.cb_start
     AND s."start_pos" <= c.cb_stop
    GROUP BY s."case_barcode"
),

/* 4.  Determine the maximum weighted-average copy number across all cases */
max_avg AS (
    SELECT MAX(weighted_sum / NULLIF(total_overlap,0)) AS max_weighted_avg
    FROM overlap_stats
)

SELECT
    o."case_barcode",
    ROUND(o.weighted_sum / o.total_overlap, 4) AS weighted_avg_copy_number
FROM overlap_stats o
JOIN max_avg m
  ON (o.weighted_sum / o.total_overlap) = m.max_weighted_avg
ORDER BY o."case_barcode";