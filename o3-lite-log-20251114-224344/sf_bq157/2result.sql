WITH
-- 1. DRG2 expression (log10(normalized_count + 1)) for LGG samples
expr AS (
    SELECT
        "ParticipantBarcode",
        LOG(10, "normalized_count" + 1) AS log_expr
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED"
    WHERE "Study" = 'LGG'
      AND "Symbol" = 'DRG2'
),

-- 2. LGG participants present in the mutation table
lgg_mut_samples AS (
    SELECT DISTINCT
        "ParticipantBarcode"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'LGG'
),

-- 3. Expression restricted to participants with mutation data
expr_lgg AS (
    SELECT
        e."ParticipantBarcode",
        e.log_expr
    FROM expr e
    JOIN lgg_mut_samples m
      ON e."ParticipantBarcode" = m."ParticipantBarcode"
),

-- 4. Average DRG2 expression per participant
patient_avg AS (
    SELECT
        "ParticipantBarcode",
        AVG(log_expr) AS avg_expr
    FROM expr_lgg
    GROUP BY
        "ParticipantBarcode"
),

-- 5. Participants with PASS TP53 mutation
tp53_mut AS (
    SELECT DISTINCT
        "ParticipantBarcode"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'LGG'
      AND "Hugo_Symbol" = 'TP53'
      AND "FILTER" = 'PASS'
),

-- 6. Label participants by mutation status
labeled AS (
    SELECT
        p."ParticipantBarcode",
        p.avg_expr,
        CASE WHEN t."ParticipantBarcode" IS NOT NULL THEN 'YES' ELSE 'NO' END AS mutation_status
    FROM patient_avg p
    LEFT JOIN tp53_mut t
      ON p."ParticipantBarcode" = t."ParticipantBarcode"
),

-- 7. Aggregate statistics needed for Welch's t-test
stats AS (
    SELECT
        SUM(CASE WHEN mutation_status = 'YES' THEN 1 ELSE 0 END)                       AS Ny,
        SUM(CASE WHEN mutation_status = 'NO'  THEN 1 ELSE 0 END)                       AS Nn,
        SUM(CASE WHEN mutation_status = 'YES' THEN avg_expr ELSE 0 END)                AS Sy,
        SUM(CASE WHEN mutation_status = 'NO'  THEN avg_expr ELSE 0 END)                AS Sn,
        SUM(CASE WHEN mutation_status = 'YES' THEN POWER(avg_expr, 2) ELSE 0 END)      AS Qy,
        SUM(CASE WHEN mutation_status = 'NO'  THEN POWER(avg_expr, 2) ELSE 0 END)      AS Qn
    FROM labeled
)

-- 8. Calculate means, variances, and Welch's T-score
SELECT
    Ny,
    Nn,
    ROUND(Sy / Ny, 4) AS avg_y,
    ROUND(Sn / Nn, 4) AS avg_n,
    ROUND( 
        ( (Sy / Ny) - (Sn / Nn) ) /
        SQRT(
              ( (Qy - (Sy * Sy) / Ny) / NULLIF(Ny - 1, 0) ) / Ny
            + ( (Qn - (Sn * Sn) / Nn) / NULLIF(Nn - 1, 0) ) / Nn
        )
    , 4) AS tscore
FROM stats;