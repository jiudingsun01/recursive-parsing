WITH
/* 1) LGG participants present in the mutation table (any mutation) */
lgg_participants AS (
    SELECT DISTINCT
           "ParticipantBarcode"
    FROM   PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE  "Study" = 'LGG'
),

/* 2) LGG participants carrying a TP53 mutation (FILTER = 'PASS') */
tp53_mutated AS (
    SELECT DISTINCT
           "ParticipantBarcode"
    FROM   PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE  "Study" = 'LGG'
      AND  "Hugo_Symbol" = 'TP53'
      AND  "FILTER" = 'PASS'
),

/* 3) Per-participant mean of log10(normalized_count + 1) for DRG2 */
participant_expr AS (
    SELECT
        ge."ParticipantBarcode",
        AVG( LOG(10, ge."normalized_count" + 1) ) AS avg_expr
    FROM   PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED"  ge
           INNER JOIN lgg_participants lp
               ON ge."ParticipantBarcode" = lp."ParticipantBarcode"
    WHERE  ge."Study" = 'LGG'
      AND  ge."Symbol" = 'DRG2'
    GROUP BY
        ge."ParticipantBarcode"
),

/* 4) Label each participant by TP53 mutation status */
expr_labeled AS (
    SELECT
        pe."ParticipantBarcode",
        pe.avg_expr,
        CASE 
            WHEN tm."ParticipantBarcode" IS NOT NULL THEN 'YES'
            ELSE 'NO'
        END AS tp53_mut
    FROM   participant_expr pe
           LEFT JOIN tp53_mutated tm
               ON pe."ParticipantBarcode" = tm."ParticipantBarcode"
),

/* 5) Aggregate sums and sums of squares needed for Welch’s t-test */
agg AS (
    SELECT
        SUM(CASE WHEN tp53_mut = 'YES' THEN 1 ELSE 0 END)                       AS Ny,
        SUM(CASE WHEN tp53_mut = 'NO'  THEN 1 ELSE 0 END)                       AS Nn,
        SUM(CASE WHEN tp53_mut = 'YES' THEN avg_expr ELSE 0 END)                AS Sy,
        SUM(CASE WHEN tp53_mut = 'NO'  THEN avg_expr ELSE 0 END)                AS Sn,
        SUM(CASE WHEN tp53_mut = 'YES' THEN POWER(avg_expr, 2) ELSE 0 END)      AS Qy,
        SUM(CASE WHEN tp53_mut = 'NO'  THEN POWER(avg_expr, 2) ELSE 0 END)      AS Qn
    FROM   expr_labeled
),

/* 6) Compute means, variances and final T-score */
stats AS (
    SELECT
        Ny,
        Nn,
        Sy / Ny                                                   AS avg_y,
        Sn / Nn                                                   AS avg_n,
        (Qy - Sy*Sy/NULLIF(Ny,0)) / NULLIF(Ny - 1,0)             AS var_y,
        (Qn - Sn*Sn/NULLIF(Nn,0)) / NULLIF(Nn - 1,0)             AS var_n
    FROM   agg
)

SELECT
    Ny,
    Nn,
    ROUND(avg_y, 4)  AS "avg_y",
    ROUND(avg_n, 4)  AS "avg_n",
    ROUND(
        (avg_y - avg_n) / SQRT( var_y / Ny + var_n / Nn )
    , 4)             AS "tscore"
FROM   stats;