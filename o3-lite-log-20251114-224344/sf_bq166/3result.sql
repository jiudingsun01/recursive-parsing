WITH kirc_segments AS (  -- 1.  KIRC copy-number segments
    SELECT
        "chromosome",
        "start_pos",
        "end_pos",
        "copy_number",
        "case_barcode"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "project_short_name" = 'TCGA-KIRC'
),
bands AS (               -- 2.  Cytoband definitions
    SELECT
        "chromosome",
        "cytoband_name",
        "hg38_start",
        "hg38_stop"
    FROM TCGA_MITELMAN.PROD.CYTOBANDS_HG38
),
total_cases AS (         -- 3.  Total number of distinct KIRC cases
    SELECT COUNT(DISTINCT "case_barcode") AS n_cases
    FROM kirc_segments
),
per_case_band AS (       -- 4.  Maximum copy number per case × cytoband
    SELECT
        b."chromosome",
        b."cytoband_name",
        s."case_barcode",
        MAX(s."copy_number") AS max_cn
    FROM kirc_segments s
    JOIN bands b
      ON s."chromosome" = b."chromosome"
     AND s."start_pos" <= b."hg38_stop"
     AND s."end_pos"   >= b."hg38_start"
    GROUP BY
        b."chromosome",
        b."cytoband_name",
        s."case_barcode"
),
classified AS (          -- 5.  Copy-number class per case × cytoband
    SELECT
        "chromosome",
        "cytoband_name",
        "case_barcode",
        CASE
            WHEN max_cn > 3 THEN 'Amplification'
            WHEN max_cn = 3 THEN 'Gain'
            WHEN max_cn = 2 THEN 'Normal'
            WHEN max_cn = 1 THEN 'Heterozygous Deletion'
            WHEN max_cn = 0 THEN 'Homozygous Deletion'
        END AS cnv_class
    FROM per_case_band
),
counts AS (              -- 6.  Cases per cytoband × class
    SELECT
        "chromosome",
        "cytoband_name",
        cnv_class,
        COUNT(DISTINCT "case_barcode") AS n_class_cases
    FROM classified
    GROUP BY
        "chromosome",
        "cytoband_name",
        cnv_class
)
-- 7.  Frequencies (% of total cases) per cytoband × class
SELECT
    "chromosome",
    "cytoband_name",
    cnv_class,
    ROUND(n_class_cases * 100.0 / tc.n_cases, 4) AS frequency_percentage
FROM counts
CROSS JOIN total_cases tc
ORDER BY
    "chromosome",
    "cytoband_name",
    cnv_class;