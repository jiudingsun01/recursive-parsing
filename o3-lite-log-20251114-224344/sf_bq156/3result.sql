WITH mutated AS (
    -- LGG participants carrying a PASS-filtered TP53 mutation
    SELECT DISTINCT "ParticipantBarcode"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE
    WHERE "Study" = 'LGG'
      AND "Hugo_Symbol" = 'TP53'
      AND "FILTER" = 'PASS'
),
expr AS (
    -- Per-participant mean log10(normalized_count + 1) for DRG2 expression
    SELECT
        "ParticipantBarcode",
        AVG(LOG(10, "normalized_count" + 1)) AS expr
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED
    WHERE "Study" = 'LGG'
      AND "Symbol" = 'DRG2'
    GROUP BY "ParticipantBarcode"
),
combined AS (
    -- Flag participants as mutated (1) or non-mutated (0)
    SELECT
        e."ParticipantBarcode",
        e.expr,
        CASE WHEN m."ParticipantBarcode" IS NOT NULL THEN 1 ELSE 0 END AS mutated
    FROM expr e
    LEFT JOIN mutated m
      ON e."ParticipantBarcode" = m."ParticipantBarcode"
),
agg AS (
    -- Aggregate counts and sums
    SELECT
        SUM(CASE WHEN mutated = 1 THEN 1 ELSE 0 END)                             AS n_mut,
        SUM(CASE WHEN mutated = 0 THEN 1 ELSE 0 END)                             AS n_nomut,
        SUM(CASE WHEN mutated = 1 THEN expr ELSE 0 END)                          AS sum_mut,
        SUM(CASE WHEN mutated = 0 THEN expr ELSE 0 END)                          AS sum_nomut,
        SUM(CASE WHEN mutated = 1 THEN expr * expr ELSE 0 END)                   AS sumsq_mut,
        SUM(CASE WHEN mutated = 0 THEN expr * expr ELSE 0 END)                   AS sumsq_nomut
    FROM combined
),
stats AS (
    -- Means and variances
    SELECT
        n_mut,
        n_nomut,
        sum_mut,
        sum_nomut,
        sumsq_mut,
        sumsq_nomut,
        sum_mut   / NULLIF(n_mut,   0)                                           AS mean_mut,
        sum_nomut / NULLIF(n_nomut, 0)                                           AS mean_nomut,
        CASE WHEN n_mut   > 1 THEN (sumsq_mut   - (sum_mut   * sum_mut)   / n_mut)   / (n_mut   - 1) END AS var_mut,
        CASE WHEN n_nomut > 1 THEN (sumsq_nomut - (sum_nomut * sum_nomut) / n_nomut) / (n_nomut - 1) END AS var_nomut
    FROM agg
),
t_score_calc AS (
    -- Welch’s t-score (only if criteria satisfied)
    SELECT
        CASE
            WHEN n_mut >= 10
             AND n_nomut >= 10
             AND var_mut  > 0
             AND var_nomut > 0
            THEN (mean_mut - mean_nomut)
                 / SQRT( var_mut / n_mut + var_nomut / n_nomut )
        END AS t_score
    FROM stats
)
SELECT ROUND(t_score, 2) AS "t_score"
FROM t_score_calc;