/* ---------------------------------------------------------------------------
   CNV frequencies (TCGA-BRCA, GDC release-23)
   ‑- weighted copy number per chromosome (“pseudo-cytoband” = whole chr)
   ------------------------------------------------------------------------- */

WITH
/* 1. TCGA-BRCA copy-number segments (masked) ------------------------------- */
BRCA_SEG AS (
    SELECT
        "chromosome"        AS CHR,
        "start_pos"         AS SEG_START,
        "end_pos"           AS SEG_END,
        "segment_mean"      AS SEG_MEAN,
        "case_barcode"      AS CASE_ID
    FROM TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0."COPY_NUMBER_SEGMENT_MASKED"
    WHERE "project_short_name" = 'TCGA-BRCA'
),

/* 2. Create one band per chromosome (min-max extents from the segments) ---- */
CYTO AS (
    SELECT
        CHR,
        1                              AS BAND_START,
        MAX(SEG_END)                   AS BAND_END,
        'chr' || CHR                   AS CYTOBAND
    FROM BRCA_SEG
    GROUP BY CHR
),

/* 3. Intersect segments with the chromosome-wide band --------------------- */
OVERLAP AS (
    SELECT
        c.CYTOBAND,
        c.CHR,
        c.BAND_START,
        c.BAND_END,
        s.CASE_ID,
        /* bp length of overlap */
        LEAST(s.SEG_END,   c.BAND_END)
          - GREATEST(s.SEG_START, c.BAND_START) + 1    AS OVL_LEN,
        /* convert segment_mean (log2 ratio) to absolute CN: CN = 2×2^(mean) */
        2 * POWER(2, s.SEG_MEAN)                       AS SEG_CN
    FROM CYTO  c
    JOIN BRCA_SEG s
          ON  c.CHR = s.CHR
),

/* 4. Length-weighted average CN per chr & case ---------------------------- */
BAND_CN AS (
    SELECT
        CYTOBAND,
        CHR,
        BAND_START,
        BAND_END,
        CASE_ID,
        ROUND( SUM(SEG_CN * OVL_LEN) / SUM(OVL_LEN) )  AS ROUND_CN
    FROM OVERLAP
    GROUP BY CYTOBAND, CHR, BAND_START, BAND_END, CASE_ID
),

/* 5. Assign CNV category --------------------------------------------------- */
BAND_CLASS AS (
    SELECT
        CYTOBAND,
        CHR,
        BAND_START,
        BAND_END,
        CASE_ID,
        CASE
            WHEN ROUND_CN = 0 THEN 'HOMDEL'   /* homozygous deletion   */
            WHEN ROUND_CN = 1 THEN 'HETDEL'   /* heterozygous deletion */
            WHEN ROUND_CN = 2 THEN 'DIPLOID'  /* normal diploid        */
            WHEN ROUND_CN = 3 THEN 'GAIN'     /* single-copy gain      */
            ELSE               'AMP'         /* amplification (CN>3)  */
        END AS CNV_TYPE
    FROM BAND_CN
),

/* 6. Total number of unique TCGA-BRCA cases ------------------------------- */
TOTAL AS (
    SELECT COUNT(DISTINCT CASE_ID) AS N_CASES FROM BRCA_SEG
)

/* 7. Frequency (%) of each CNV type per chromosome ------------------------ */
SELECT
    bc.CYTOBAND,
    bc.CHR,
    bc.BAND_START,
    bc.BAND_END,

    ROUND(100.0 * SUM(CASE WHEN bc.CNV_TYPE = 'HOMDEL' THEN 1 ELSE 0 END)
/ t.N_CASES, 2) AS HOMDEL_PCT,

    ROUND(100.0 * SUM(CASE WHEN bc.CNV_TYPE = 'HETDEL' THEN 1 ELSE 0 END)
/ t.N_CASES, 2) AS HETDEL_PCT,

    ROUND(100.0 * SUM(CASE WHEN bc.CNV_TYPE = 'DIPLOID' THEN 1 ELSE 0 END)
/ t.N_CASES, 2) AS DIPLOID_PCT,

    ROUND(100.0 * SUM(CASE WHEN bc.CNV_TYPE = 'GAIN' THEN 1 ELSE 0 END)
/ t.N_CASES, 2) AS GAIN_PCT,

    ROUND(100.0 * SUM(CASE WHEN bc.CNV_TYPE = 'AMP' THEN 1 ELSE 0 END)
/ t.N_CASES, 2) AS AMP_PCT

FROM BAND_CLASS bc
CROSS JOIN TOTAL t
GROUP BY
    bc.CYTOBAND,
    bc.CHR,
    bc.BAND_START,
    bc.BAND_END,
    t.N_CASES
/* Order chromosomes numerically; non-numeric (X, Y, M) follow */
ORDER BY
    COALESCE(TRY_TO_NUMBER(bc.CHR), 100),   -- numeric chr first; X/Y after
    bc.BAND_START;