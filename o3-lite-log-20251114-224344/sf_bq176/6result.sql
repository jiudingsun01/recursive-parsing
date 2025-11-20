WITH band_range AS (   -- genomic coordinates for cytoband 15q11 on chr15 (hg38)
    SELECT 
        MIN("hg38_start") AS "band_start",
        MAX("hg38_stop")  AS "band_stop"
    FROM TCGA_MITELMAN.PROD.CYTOBANDS_HG38
    WHERE "chromosome" = 'chr15'
      AND "cytoband_name" LIKE '15q11%'          -- covers 15q11, 15q11.1, 15q11.2 …
),

segments AS (          -- TCGA-LAML copy-number segments on chr15 (hg38)
    SELECT
        "case_barcode",
        "start_pos",
        "end_pos",
        "segment_mean"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_MASKED_HG38_GDC_R14
    WHERE "project_short_name" = 'TCGA-LAML'
      AND "chromosome" = '15'                    -- chromosome 15 (R14 is without “chr” prefix)
),

overlaps AS (          -- intersect segments with the 15q11 band region
    SELECT
        s."case_barcode",
        GREATEST(s."start_pos", br."band_start")           AS "ov_start",
        LEAST(s."end_pos",   br."band_stop")              AS "ov_end",
        s."segment_mean"
    FROM segments s
    CROSS JOIN band_range br
    WHERE s."end_pos"   >= br."band_start"
      AND s."start_pos" <= br."band_stop"
),

weighted AS (          -- compute length-weighted average copy number per case
    SELECT
        "case_barcode",
        SUM( (2 * POWER(2, "segment_mean")) * ( "ov_end" - "ov_start" + 1) ) 
          / SUM( "ov_end" - "ov_start" + 1 )               AS "weighted_avg_copy_number"
    FROM overlaps
    WHERE "ov_end" >= "ov_start"                           -- ensure positive overlap
    GROUP BY "case_barcode"
),

ranked AS (            -- rank cases by weighted average copy number
    SELECT
        "case_barcode",
        "weighted_avg_copy_number",
        RANK() OVER (ORDER BY "weighted_avg_copy_number" DESC) AS "rk"
    FROM weighted
)

-- final result: case barcode(s) with the highest weighted average CN in 15q11
SELECT 
    "case_barcode",
    ROUND("weighted_avg_copy_number", 4) AS "weighted_avg_copy_number"
FROM ranked
WHERE "rk" = 1
ORDER BY "case_barcode";