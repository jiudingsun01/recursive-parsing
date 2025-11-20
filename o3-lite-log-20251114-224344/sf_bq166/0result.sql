/*--------------------------------------------------------------
  Cytoband-level CNV subtype frequencies for TCGA-KIRC
--------------------------------------------------------------*/
WITH kirc_segments AS (          -- 1. TCGA-KIRC allele-specific CN segments
    SELECT
        "case_barcode",
        "chromosome",
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "project_short_name" = 'TCGA-KIRC'
),
total_cases AS (                 -- 2. total distinct cases
    SELECT COUNT(DISTINCT "case_barcode") AS total_n
    FROM kirc_segments
),
segment_cytoband AS (            -- 3. intersect segments with cytobands
    SELECT
        ks."case_barcode",
        cb."chromosome",
        cb."cytoband_name",
        ks."copy_number"
    FROM kirc_segments ks
    JOIN TCGA_MITELMAN.PROD.CYTOBANDS_HG38 cb
      ON cb."chromosome"  = ks."chromosome"
     AND cb."hg38_start" < ks."end_pos"
     AND cb."hg38_stop"  > ks."start_pos"
),
max_copy_per_band AS (           -- 4. max CN per (case, cytoband)
    SELECT
        "case_barcode",
        "chromosome",
        "cytoband_name",
        MAX("copy_number") AS max_copy
    FROM segment_cytoband
    GROUP BY
        "case_barcode",
        "chromosome",
        "cytoband_name"
),
classified AS (                  -- 5. classify into CNV subtypes
    SELECT
        "chromosome",
        "cytoband_name",
        "case_barcode",
        CASE
            WHEN max_copy > 3 THEN 'Amplification'
            WHEN max_copy = 3 THEN 'Gain'
            WHEN max_copy = 2 THEN 'Normal'
            WHEN max_copy = 1 THEN 'Heterozygous Deletion'
            WHEN max_copy = 0 THEN 'Homozygous Deletion'
            ELSE 'Unclassified'
        END AS cnv_subtype
    FROM max_copy_per_band
)
-- 6. frequency (%) of each subtype per cytoband
SELECT
    "chromosome",
    "cytoband_name",
    cnv_subtype,
    ROUND(
        100.0 * COUNT(DISTINCT "case_barcode")
        / (SELECT total_n FROM total_cases),
        4
    ) AS frequency_percentage
FROM classified
WHERE cnv_subtype <> 'Unclassified'
GROUP BY
    "chromosome",
    "cytoband_name",
    cnv_subtype
ORDER BY
    "chromosome",
    "cytoband_name",
    cnv_subtype;