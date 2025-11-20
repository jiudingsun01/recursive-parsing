WITH cytoband AS (          -- genomic coordinates for 15q11 (hg38)
    SELECT
        "hg38_start"  AS band_start,
        "hg38_stop"   AS band_stop
    FROM TCGA_MITELMAN.PROD.CYTOBANDS_HG38
    WHERE "chromosome" = 'chr15'
      AND "cytoband_name" = '15q11'
    LIMIT 1
),
segments AS (               -- TCGA-LAML allelic CN segments overlapping chr15
    SELECT
        s."case_barcode"   AS CASE_BARCODE,
        s."start_pos"      AS START_POS,
        s."end_pos"        AS END_POS,
        s."copy_number"    AS COPY_NUMBER
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23 s
    JOIN cytoband b
      ON s."chromosome" = 'chr15'
    WHERE s."project_short_name" = 'TCGA-LAML'
      AND s."end_pos"   >= b.band_start         -- overlap with 15q11
      AND s."start_pos" <= b.band_stop
),
overlaps AS (               -- exact overlap length within 15q11
    SELECT
        CASE_BARCODE,
        GREATEST(START_POS, b.band_start)                       AS OVERLAP_START,
        LEAST   (END_POS,   b.band_stop)                        AS OVERLAP_END,
        COPY_NUMBER,
        LEAST(END_POS, b.band_stop) - GREATEST(START_POS, b.band_start) + 1
            AS OVERLAP_LEN
    FROM segments
    CROSS JOIN cytoband b
),
weighted AS (               -- weighted average CN per case
    SELECT
        CASE_BARCODE,
        SUM(OVERLAP_LEN * COPY_NUMBER) / SUM(OVERLAP_LEN) AS WEIGHTED_AVG_COPY_NUMBER
    FROM overlaps
    GROUP BY CASE_BARCODE
),
ranked AS (                 -- rank to find the highest value(s)
    SELECT
        *,
        RANK() OVER (ORDER BY WEIGHTED_AVG_COPY_NUMBER DESC) AS RN
    FROM weighted
)
SELECT
    CASE_BARCODE,
    ROUND(WEIGHTED_AVG_COPY_NUMBER, 4) AS WEIGHTED_AVG_COPY_NUMBER
FROM ranked
WHERE RN = 1                -- highest weighted average copy number
ORDER BY CASE_BARCODE;