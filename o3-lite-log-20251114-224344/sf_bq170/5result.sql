WITH brca_segments AS (   -- all copy-number segments for TCGA-BRCA in Release 23
    SELECT
        "chromosome",
        "start_pos",
        "end_pos",
        "case_barcode",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "project_short_name" = 'TCGA-BRCA'
),

total_cases AS (          -- number of unique BRCA cases
    SELECT COUNT(DISTINCT "case_barcode") AS n_cases
    FROM brca_segments
),

band_case_overlap AS (    -- segment / cytoband overlaps with overlap length
    SELECT
        s."case_barcode",
        c."cytoband_name",
        c."chromosome",
        c."hg38_start",
        c."hg38_stop",
        /* overlap length (always >0 due to join condition) */
        LEAST(s."end_pos",  c."hg38_stop")
        - GREATEST(s."start_pos", c."hg38_start")
        + 1                                           AS overlap_len,
        s."copy_number"
    FROM brca_segments  s
    JOIN TCGA_MITELMAN.PROD.CYTOBANDS_HG38  c
         ON s."chromosome"       = c."chromosome"
        AND s."end_pos"          >= c."hg38_start"
        AND s."start_pos"        <= c."hg38_stop"
),

weighted_cn AS (          -- overlap-weighted average copy number per (case, cytoband)
    SELECT
        "case_barcode",
        "cytoband_name",
        "chromosome",
        "hg38_start",
        "hg38_stop",
        SUM(overlap_len * "copy_number")::FLOAT
        / SUM(overlap_len)::FLOAT                     AS weighted_cn
    FROM band_case_overlap
    GROUP BY
        "case_barcode",
        "cytoband_name",
        "chromosome",
        "hg38_start",
        "hg38_stop"
),

rounded_cn AS (           -- round to nearest integer
    SELECT
        *,
        ROUND(weighted_cn)                             AS cn_rounded
    FROM weighted_cn
),

cnv_classified AS (       -- assign CNV category
    SELECT
        "cytoband_name",
        "hg38_start",
        "hg38_stop",
        "case_barcode",
        CASE
            WHEN cn_rounded = 0 THEN 'HOMOZYGOUS_DELETION'
            WHEN cn_rounded = 1 THEN 'HETEROZYGOUS_DELETION'
            WHEN cn_rounded = 2 THEN 'DIPLOID'
            WHEN cn_rounded = 3 THEN 'GAIN'
            ELSE                        'AMPLIFICATION'
        END                                             AS cnv_type
    FROM rounded_cn
),

freqs AS (                -- frequency (%) of each CNV type per cytoband
    SELECT
        c."cytoband_name",
        c."hg38_start",
        c."hg38_stop",
        ROUND(100.0 * SUM(CASE WHEN cnv_type = 'HOMOZYGOUS_DELETION'   THEN 1 END) / t.n_cases, 2) AS percent_homozygous_deletion,
        ROUND(100.0 * SUM(CASE WHEN cnv_type = 'HETEROZYGOUS_DELETION' THEN 1 END) / t.n_cases, 2) AS percent_heterozygous_deletion,
        ROUND(100.0 * SUM(CASE WHEN cnv_type = 'DIPLOID'               THEN 1 END) / t.n_cases, 2) AS percent_diploid,
        ROUND(100.0 * SUM(CASE WHEN cnv_type = 'GAIN'                  THEN 1 END) / t.n_cases, 2) AS percent_gain,
        ROUND(100.0 * SUM(CASE WHEN cnv_type = 'AMPLIFICATION'         THEN 1 END) / t.n_cases, 2) AS percent_amplification
    FROM cnv_classified  c
    CROSS JOIN total_cases t           -- provides n_cases for percentage calculation
    GROUP BY
        c."cytoband_name",
        c."hg38_start",
        c."hg38_stop",
        t.n_cases
)

SELECT
    "cytoband_name",
    "hg38_start",
    "hg38_stop",
    percent_homozygous_deletion,
    percent_heterozygous_deletion,
    percent_diploid,
    percent_gain,
    percent_amplification
FROM freqs
ORDER BY "cytoband_name";