WITH
-- 1.  LGG participants having a TP53 mutation that passed all filters
tp53_mutated AS (
    SELECT DISTINCT "ParticipantBarcode"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE
    WHERE "Study" = 'LGG'
      AND "Hugo_Symbol" = 'TP53'
      AND "FILTER" = 'PASS'
),
-- 2.  DRG2 expression per LGG participant (primary-tumour samples only)
expr_per_patient AS (
    SELECT
        "ParticipantBarcode",
        AVG(LOG("normalized_count" + 1 , 10))     AS expr          -- log10(normalized_count+1)
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED
    WHERE "Study"               = 'LGG'
      AND "Symbol"              = 'DRG2'
      AND "SampleTypeLetterCode"= 'TP'            -- primary solid tumour
    GROUP BY "ParticipantBarcode"
),
-- 3.  Combine expression with mutation flag
expr_flagged AS (
    SELECT
        e."ParticipantBarcode",
        e.expr,
        IFF(m."ParticipantBarcode" IS NULL, 0, 1) AS is_mut
    FROM expr_per_patient e
    LEFT JOIN tp53_mutated m
           ON e."ParticipantBarcode" = m."ParticipantBarcode"
),
-- 4.  Calculate counts, means, and variances for both groups
stats AS (
    SELECT
        SUM( CASE WHEN is_mut = 1 THEN 1 ELSE 0 END )                              AS n_mut,
        SUM( CASE WHEN is_mut = 1 THEN expr ELSE 0 END )                           AS sum_mut,
        SUM( CASE WHEN is_mut = 1 THEN expr*expr ELSE 0 END )                      AS sq_sum_mut,
        SUM( CASE WHEN is_mut = 0 THEN 1 ELSE 0 END )                              AS n_non,
        SUM( CASE WHEN is_mut = 0 THEN expr ELSE 0 END )                           AS sum_non,
        SUM( CASE WHEN is_mut = 0 THEN expr*expr ELSE 0 END )                      AS sq_sum_non
    FROM expr_flagged
)
SELECT
    -- compute Welch's t-score (rounded to 2 decimals), only if both groups are valid
    ROUND(
        (mean_mut - mean_non)
        / SQRT( var_mut / n_mut + var_non / n_non )
    , 2)                                                                    AS t_score
FROM (
    SELECT
        n_mut,
        n_non,
        sum_mut     / n_mut                                                 AS mean_mut,
        sum_non     / n_non                                                 AS mean_non,
        DECODE(n_mut, 1, NULL, (sq_sum_mut - (sum_mut*sum_mut)/n_mut)/(n_mut-1)) AS var_mut,
        DECODE(n_non, 1, NULL, (sq_sum_non - (sum_non*sum_non)/n_non)/(n_non-1)) AS var_non
    FROM stats
)
WHERE n_mut  >= 10
  AND n_non  >= 10
  AND var_mut IS NOT NULL AND var_mut > 0
  AND var_non IS NOT NULL AND var_non > 0;