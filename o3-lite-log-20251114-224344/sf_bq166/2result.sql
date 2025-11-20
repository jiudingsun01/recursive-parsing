/*---------------------------------------------------------------------------
  Frequency of CNV sub-types (Amplification, Gain, Normal, Heterozygous
  Deletion, Homozygous Deletion) per cytoband for TCGA-KIRC samples
---------------------------------------------------------------------------*/
WITH kirc_segments AS (           -- 1.  Keep only KIRC allelic CNV segments
    SELECT
        "case_barcode",
        "chromosome",
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "project_short_name" = 'TCGA-KIRC'
      AND "copy_number" IS NOT NULL
),
total_cases AS (                  -- 2.  Total distinct cases in TCGA-KIRC
    SELECT COUNT(DISTINCT "case_barcode") AS n_cases
    FROM kirc_segments
),
band_overlaps AS (                -- 3.  Intersect segments with cytobands
    SELECT
        k."case_barcode",
        c."chromosome",
        c."cytoband_name",
        MAX(k."copy_number") AS max_copy_number            -- max CN in band
    FROM kirc_segments k
    JOIN TCGA_MITELMAN.PROD.CYTOBANDS_HG38 c
      ON k."chromosome" = c."chromosome"
     AND k."start_pos" <= c."hg38_stop"
     AND k."end_pos"   >= c."hg38_start"
    GROUP BY
        k."case_barcode",
        c."chromosome",
        c."cytoband_name"
),
band_class AS (                   -- 4.  Classify max CN value
    SELECT
        "case_barcode",
        "chromosome",
        "cytoband_name",
        CASE
            WHEN max_copy_number > 3 THEN 'Amplification'
            WHEN max_copy_number = 3 THEN 'Gain'
            WHEN max_copy_number = 2 THEN 'Normal'
            WHEN max_copy_number = 1 THEN 'Heterozygous Deletion'
            WHEN max_copy_number = 0 THEN 'Homozygous Deletion'
            ELSE 'Other'
        END AS alteration_class
    FROM band_overlaps
),
band_frequencies AS (             -- 5.  Count cases per band & class
    SELECT
        "chromosome",
        "cytoband_name",
        alteration_class,
        COUNT(DISTINCT "case_barcode") AS n_cases_per_class
    FROM band_class
    GROUP BY
        "chromosome",
        "cytoband_name",
        alteration_class
)
-- 6.  Convert counts to percentages and display results
SELECT
    f."chromosome",
    f."cytoband_name",
    f.alteration_class,
    ROUND( (f.n_cases_per_class * 100.0) / tc.n_cases , 4) AS frequency_percentage
FROM band_frequencies f
CROSS JOIN total_cases tc
ORDER BY
    CASE
        WHEN f."chromosome" = 'chrX' THEN 23
        WHEN f."chromosome" = 'chrY' THEN 24
        ELSE TO_NUMBER(REPLACE(f."chromosome",'chr',''))
    END,
    f."cytoband_name";