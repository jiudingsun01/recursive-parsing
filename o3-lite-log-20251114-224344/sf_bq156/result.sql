WITH tp53_mutated AS (          -- LGG participants with at least one PASS TP53 mutation
    SELECT DISTINCT "ParticipantBarcode" AS participant
    FROM "PANCANCER_ATLAS_1"."PANCANCER_ATLAS_FILTERED"."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'LGG'
      AND "Hugo_Symbol" = 'TP53'
      AND "FILTER" = 'PASS'
),
expr AS (                       -- average log10(normalized_count + 1) of DRG2 per participant
    SELECT
        "ParticipantBarcode"                              AS participant,
        AVG( LOG(10, "normalized_count" + 1) )            AS expr_value
    FROM "PANCANCER_ATLAS_1"."PANCANCER_ATLAS_FILTERED"."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED"
    WHERE "Study" = 'LGG'
      AND "Symbol" = 'DRG2'
    GROUP BY "ParticipantBarcode"
),
classified AS (                 -- label participants as TP53-mutated or wild-type
    SELECT
        e.participant,
        e.expr_value,
        CASE WHEN m.participant IS NOT NULL THEN 'MUT' ELSE 'WT' END AS grp
    FROM expr e
    LEFT JOIN tp53_mutated m
           ON e.participant = m.participant
),
stats AS (                      -- aggregate group statistics
    SELECT
        SUM(CASE WHEN grp = 'MUT' THEN 1 ELSE 0 END)                  AS n_mut,
        AVG(CASE WHEN grp = 'MUT' THEN expr_value END)                AS mean_mut,
        VAR_SAMP(CASE WHEN grp = 'MUT' THEN expr_value END)           AS var_mut,
        SUM(CASE WHEN grp = 'WT'  THEN 1 ELSE 0 END)                  AS n_wt,
        AVG(CASE WHEN grp = 'WT'  THEN expr_value END)                AS mean_wt,
        VAR_SAMP(CASE WHEN grp = 'WT'  THEN expr_value END)           AS var_wt
    FROM classified
)
SELECT
    CASE
        WHEN n_mut >= 10
         AND n_wt  >= 10
         AND var_mut > 0
         AND var_wt  > 0
        THEN ROUND(
                (mean_mut - mean_wt)
                / SQRT( var_mut / n_mut + var_wt / n_wt )
             , 2)
        ELSE NULL
    END AS "t_score"
FROM stats;