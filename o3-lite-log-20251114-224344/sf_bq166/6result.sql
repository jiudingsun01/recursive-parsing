WITH base_segments AS (
    /* 1.  Restrict to TCGA-KIRC samples */
    SELECT
        "case_barcode",
        "chromosome",
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "project_short_name" = 'TCGA-KIRC'
),
cytobands AS (
    /* 2.  Cytoband definitions */
    SELECT
        "chromosome",
        "cytoband_name",
        "hg38_start",
        "hg38_stop"
    FROM TCGA_MITELMAN.PROD.CYTOBANDS_HG38
),
segment_cytoband_overlap AS (
    /* 3.  Keep segments that actually overlap each cytoband */
    SELECT
        s."case_barcode",
        c."chromosome",
        c."cytoband_name",
        s."copy_number"
    FROM base_segments  s
    JOIN cytobands     c
      ON  s."chromosome"            = c."chromosome"
      AND s."start_pos"             <= c."hg38_stop"
      AND s."end_pos"               >= c."hg38_start"
),
max_copy_per_case_cytoband AS (
    /* 4.  Maximum copy number per (case, cytoband) */
    SELECT
        "case_barcode",
        "chromosome",
        "cytoband_name",
        MAX("copy_number") AS "max_copy_number"
    FROM segment_cytoband_overlap
    GROUP BY
        "case_barcode",
        "chromosome",
        "cytoband_name"
),
classified AS (
    /* 5.  Categorise maximum copy number */
    SELECT
        "case_barcode",
        "chromosome",
        "cytoband_name",
        CASE
            WHEN "max_copy_number" > 3 THEN 'Amplification'
            WHEN "max_copy_number" = 3 THEN 'Gain'
            WHEN "max_copy_number" = 2 THEN 'Normal'
            WHEN "max_copy_number" = 1 THEN 'Heterozygous Deletion'
            WHEN "max_copy_number" = 0 THEN 'Homozygous Deletion'
            ELSE 'Other'
        END AS "subtype"
    FROM max_copy_per_case_cytoband
),
total_cases AS (
    /* 6.  Total number of distinct TCGA-KIRC cases */
    SELECT COUNT(DISTINCT "case_barcode") AS "n_cases"
    FROM base_segments
),
subtype_counts AS (
    /* 7.  Count cases of each subtype per cytoband */
    SELECT
        "chromosome",
        "cytoband_name",
        "subtype",
        COUNT(DISTINCT "case_barcode") AS "case_count"
    FROM classified
    GROUP BY
        "chromosome",
        "cytoband_name",
        "subtype"
)
SELECT
    sc."chromosome",
    sc."cytoband_name",
    sc."subtype",
    ROUND(sc."case_count" * 100.0 / tc."n_cases", 4) AS "frequency_percentage"
FROM subtype_counts sc
CROSS JOIN total_cases tc
/* 8.  Sort by chromosome (1-22, X), cytoband, then subtype */
ORDER BY
    CASE 
        WHEN REGEXP_REPLACE(sc."chromosome", 'chr', '') = 'X' 
             THEN 23
        ELSE TRY_TO_NUMBER(REGEXP_REPLACE(sc."chromosome", 'chr', ''))
    END,
    sc."cytoband_name",
    sc."subtype";