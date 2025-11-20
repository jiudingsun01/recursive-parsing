WITH
-- 1. Average DRG2 expression (log10(normalized_count + 1)) per participant in LGG
expr AS (
    SELECT
        "ParticipantBarcode",
        AVG(LOG("normalized_count" + 1, 10)) AS expr_val
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED"
    WHERE "Study" = 'LGG'
      AND "Symbol" = 'DRG2'
    GROUP BY "ParticipantBarcode"
),

-- 2. Participants with PASS-filtered TP53 mutation in LGG
tp53_mut AS (
    SELECT DISTINCT "ParticipantBarcode"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'LGG'
      AND "Hugo_Symbol" = 'TP53'
      AND "FILTER" = 'PASS'
),

-- 3. Summarise counts, sums, squared sums for mutated vs non-mutated groups
stats AS (
    SELECT
        SUM(CASE WHEN tm."ParticipantBarcode" IS NOT NULL THEN e.expr_val ELSE 0 END)                      AS S_y,
        SUM(CASE WHEN tm."ParticipantBarcode" IS NOT NULL THEN e.expr_val * e.expr_val ELSE 0 END)         AS Q_y,
        SUM(CASE WHEN tm."ParticipantBarcode" IS NOT NULL THEN 1 ELSE 0 END)                               AS N_y,

        SUM(CASE WHEN tm."ParticipantBarcode" IS NULL THEN e.expr_val ELSE 0 END)                          AS S_n,
        SUM(CASE WHEN tm."ParticipantBarcode" IS NULL THEN e.expr_val * e.expr_val ELSE 0 END)             AS Q_n,
        SUM(CASE WHEN tm."ParticipantBarcode" IS NULL THEN 1 ELSE 0 END)                                   AS N_n
    FROM expr e
    LEFT JOIN tp53_mut tm
      ON e."ParticipantBarcode" = tm."ParticipantBarcode"
),

-- 4. Compute means and variances
computed AS (
    SELECT
        N_y,
        N_n,
        S_y / NULLIF(N_y,0)                                                     AS mean_y,
        CASE WHEN N_y > 1 THEN (Q_y - (S_y * S_y) / N_y) / (N_y - 1) END        AS var_y,
        S_n / NULLIF(N_n,0)                                                     AS mean_n,
        CASE WHEN N_n > 1 THEN (Q_n - (S_n * S_n) / N_n) / (N_n - 1) END        AS var_n
    FROM stats
)

-- 5. Compute and return t-score (Welch’s t-test), rounded to 2 decimals
SELECT
    ROUND(
        (mean_y - mean_n)
        / SQRT( (var_y / N_y) + (var_n / N_n) )
    , 2) AS t_score
FROM computed
WHERE N_y >= 10
  AND N_n >= 10
  AND var_y > 0
  AND var_n > 0;