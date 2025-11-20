WITH expr_per_participant AS (
    /* 1. Average log10(normalized_count + 1) expression of DRG2 per participant in LGG */
    SELECT
        "ParticipantBarcode",
        AVG( LOG(10, "normalized_count" + 1) ) AS expr_avg
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED
    WHERE
        "Study" = 'LGG'
        AND "Symbol" = 'DRG2'
    GROUP BY
        "ParticipantBarcode"
),
tp53_mutated AS (
    /* 2. LGG participants with a PASS-filtered TP53 mutation */
    SELECT DISTINCT
        "ParticipantBarcode"
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE
    WHERE
        "Study" = 'LGG'
        AND "Hugo_Symbol" = 'TP53'
        AND "FILTER" = 'PASS'
),
joined AS (
    /* 3. Merge expression with mutation status */
    SELECT
        e."ParticipantBarcode",
        e.expr_avg                                AS expr,
        CASE WHEN m."ParticipantBarcode" IS NOT NULL THEN 1 ELSE 0 END AS is_mut
    FROM
        expr_per_participant e
    LEFT JOIN
        tp53_mutated m
    ON
        e."ParticipantBarcode" = m."ParticipantBarcode"
),
mut_stats AS (
    /* 4. Statistics for TP53-mutated group */
    SELECT
        COUNT(*)          AS n_mut,
        AVG(expr)         AS mean_mut,
        VAR_SAMP(expr)    AS var_mut
    FROM joined
    WHERE is_mut = 1
),
non_stats AS (
    /* 5. Statistics for non-mutated group */
    SELECT
        COUNT(*)          AS n_non,
        AVG(expr)         AS mean_non,
        VAR_SAMP(expr)    AS var_non
    FROM joined
    WHERE is_mut = 0
)
SELECT
    ROUND(
        (m.mean_mut - n.mean_non)
        /
        SQRT( (m.var_mut / m.n_mut) + (n.var_non / n.n_non) )
    , 2) AS "t_score"
FROM
    mut_stats m,
    non_stats n
WHERE
    m.n_mut  >= 10
    AND n.n_non >= 10
    AND m.var_mut  > 0
    AND n.var_non > 0;