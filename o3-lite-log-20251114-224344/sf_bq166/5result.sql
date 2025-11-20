WITH
/* 1 ── TCGA-KIRC segment data */
segments AS (
    SELECT
        "case_barcode",
        "chromosome",
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "project_short_name" = 'TCGA-KIRC'
),

/* 2 ── Cytoband definitions */
cytobands AS (
    SELECT
        "chromosome",
        "cytoband_name",
        "hg38_start",
        "hg38_stop"
    FROM TCGA_MITELMAN.PROD.CYTOBANDS_HG38
),

/* 3 ── Segment ↔ cytoband overlaps */
overlaps AS (
    SELECT
        s."case_barcode",
        c."chromosome",
        c."cytoband_name",
        s."copy_number"
    FROM segments AS s
    JOIN cytobands AS c
      ON s."chromosome" = c."chromosome"
     AND GREATEST(s."start_pos", c."hg38_start") < LEAST(s."end_pos", c."hg38_stop")
),

/* 4 ── Maximum copy number per case & cytoband */
max_cn AS (
    SELECT
        "case_barcode",
        "chromosome",
        "cytoband_name",
        MAX("copy_number") AS "max_copy_number"
    FROM overlaps
    GROUP BY "case_barcode", "chromosome", "cytoband_name"
),

/* 5 ── Classify CNV subtype */
classified AS (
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
    FROM max_cn
),

/* 6 ── Total number of distinct TCGA-KIRC cases */
total_cases AS (
    SELECT COUNT(DISTINCT "case_barcode") AS "n_cases"
    FROM segments
),

/* 7 ── Count distinct cases per cytoband & subtype */
counts AS (
    SELECT
        "chromosome",
        "cytoband_name",
        "subtype",
        COUNT(DISTINCT "case_barcode") AS "case_count"
    FROM classified
    GROUP BY "chromosome", "cytoband_name", "subtype"
),

/* 8 ── Convert counts to percentages */
freqs AS (
    SELECT
        cnt."chromosome",
        cnt."cytoband_name",
        cnt."subtype",
        ROUND(cnt."case_count" * 100.0 / tc."n_cases", 4) AS "frequency_percent"
    FROM counts AS cnt
    CROSS JOIN total_cases AS tc
)

/* 9 ── Final ordered result */
SELECT
    "chromosome",
    "cytoband_name",
    "subtype",
    "frequency_percent"
FROM freqs
ORDER BY
    "chromosome",
    "cytoband_name",
    "subtype";