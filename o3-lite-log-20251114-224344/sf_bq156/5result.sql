WITH expr_per_patient AS (
    -- 1. Average log10(normalized_count + 1) expression of DRG2 per LGG participant
    SELECT 
        "ParticipantBarcode" AS patient,
        AVG(LOG(10, "normalized_count" + 1)) AS expr
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED
    WHERE 
        "Study" = 'LGG'
        AND "Symbol" = 'DRG2'
    GROUP BY 
        "ParticipantBarcode"
), tp53_mutated AS (
    -- 2. LGG participants with at least one PASS-filtered TP53 mutation
    SELECT DISTINCT 
        "ParticipantBarcode" AS patient
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE
    WHERE 
        "Study" = 'LGG'
        AND "Hugo_Symbol" = 'TP53'
        AND "FILTER" = 'PASS'
), expr_with_status AS (
    -- 3. Attach mutation status to expression data
    SELECT 
        e.patient,
        e.expr,
        CASE 
            WHEN m.patient IS NOT NULL THEN 'MUT'   -- TP53-mutated
            ELSE 'WT'                               -- TP53 wild-type
        END AS grp
    FROM expr_per_patient e
    LEFT JOIN tp53_mutated m
        ON e.patient = m.patient
), grp_stats AS (
    -- 4. Compute sample size, mean, and variance for each group
    SELECT
        grp,
        COUNT(*)               AS n,
        AVG(expr)              AS mean_expr,
        VAR_SAMP(expr)         AS var_expr
    FROM expr_with_status
    GROUP BY grp
)
-- 5. Compute Welch’s t-score (only if both groups meet criteria)
SELECT 
    ROUND(
        (mut.mean_expr - wt.mean_expr)
        / SQRT( (mut.var_expr / mut.n) + (wt.var_expr / wt.n) )
    , 2) AS t_score
FROM 
    (SELECT * FROM grp_stats WHERE grp = 'MUT') mut,
    (SELECT * FROM grp_stats WHERE grp = 'WT')  wt
WHERE 
    mut.n >= 10 AND wt.n >= 10
    AND mut.var_expr > 0 AND wt.var_expr > 0;