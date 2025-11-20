WITH expr AS (
    -- average log10(normalized_count + 1) for DRG2 per participant in LGG
    SELECT 
        "ParticipantBarcode",
        AVG( LOG(10, "normalized_count" + 1) ) AS expr
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED
    WHERE "Study" = 'LGG'
      AND "Symbol" = 'DRG2'
    GROUP BY "ParticipantBarcode"
),
mutated AS (
    -- participants with at least one PASS TP53 mutation in LGG
    SELECT DISTINCT 
        "ParticipantBarcode"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE
    WHERE "Study" = 'LGG'
      AND "Hugo_Symbol" = 'TP53'
      AND "FILTER" = 'PASS'
),
expr_grouped AS (
    -- assign mutation status to each participant with expression data
    SELECT 
        e."ParticipantBarcode",
        CASE WHEN m."ParticipantBarcode" IS NOT NULL THEN 'MUT' ELSE 'WT' END AS grp,
        e.expr
    FROM expr e
    LEFT JOIN mutated m
      ON e."ParticipantBarcode" = m."ParticipantBarcode"
),
stats AS (
    -- compute count, mean and variance for each group
    SELECT 
        grp,
        COUNT(*)       AS n,
        AVG(expr)      AS mean_expr,
        VAR_SAMP(expr) AS var_expr
    FROM expr_grouped
    GROUP BY grp
),
calc AS (
    -- pivot statistics for t-score calculation
    SELECT
        MAX(CASE WHEN grp = 'MUT' THEN mean_expr END) AS mean_mut,
        MAX(CASE WHEN grp = 'WT'  THEN mean_expr END) AS mean_wt,
        MAX(CASE WHEN grp = 'MUT' THEN var_expr  END) AS var_mut,
        MAX(CASE WHEN grp = 'WT'  THEN var_expr  END) AS var_wt,
        MAX(CASE WHEN grp = 'MUT' THEN n END)        AS n_mut,
        MAX(CASE WHEN grp = 'WT'  THEN n END)        AS n_wt
    FROM stats
)
SELECT 
    ROUND( 
        (mean_mut - mean_wt)
        /
        SQRT( (var_mut / n_mut) + (var_wt / n_wt) )
    , 2) AS "t_score"
FROM calc
WHERE 
    n_mut >= 10 
    AND n_wt  >= 10 
    AND var_mut > 0 
    AND var_wt  > 0;