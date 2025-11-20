WITH
/* 1) Identify LGG participants and mark those with a PASS-filtered TP53 mutation */
lgg_mut AS (
    SELECT
        "ParticipantBarcode",
        MAX(CASE WHEN "Hugo_Symbol" = 'TP53' AND "FILTER" = 'PASS' THEN 1 ELSE 0 END) AS has_tp53_mut
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'LGG'
    GROUP BY "ParticipantBarcode"
),

/* 2) Per-participant mean log10(expression) for DRG2, restricted to participants above */
expr_per_pt AS (
    SELECT
        e."ParticipantBarcode",
        AVG( LOG( e."normalized_count" + 1 , 10 ) ) AS avg_log_expr
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED" e
    JOIN lgg_mut m
      ON m."ParticipantBarcode" = e."ParticipantBarcode"
    WHERE e."Study" = 'LGG'
      AND e."Symbol" = 'DRG2'
    GROUP BY e."ParticipantBarcode"
),

/* 3) Attach TP53-mutation flag */
expr_flag AS (
    SELECT
        p."ParticipantBarcode",
        p.avg_log_expr,
        m.has_tp53_mut
    FROM expr_per_pt p
    JOIN lgg_mut m
      ON p."ParticipantBarcode" = m."ParticipantBarcode"
),

/* 4) Aggregate sums required for Welch t-test */
agg AS (
    SELECT
        COUNT_IF(has_tp53_mut = 1)                                                    AS Ny,
        COUNT_IF(has_tp53_mut = 0)                                                    AS Nn,
        SUM(CASE WHEN has_tp53_mut = 1 THEN avg_log_expr ELSE 0 END)                 AS Sy,
        SUM(CASE WHEN has_tp53_mut = 1 THEN POWER(avg_log_expr, 2) ELSE 0 END)       AS Qy,
        SUM(CASE WHEN has_tp53_mut = 0 THEN avg_log_expr ELSE 0 END)                 AS Sn,
        SUM(CASE WHEN has_tp53_mut = 0 THEN POWER(avg_log_expr, 2) ELSE 0 END)       AS Qn
    FROM expr_flag
)

/* 5) Compute means, variances, and Welch’s t-score */
SELECT
    Ny,
    Nn,
    Sy / Ny                                                                            AS avg_y,
    Sn / Nn                                                                            AS avg_n,
    CASE
        WHEN Ny > 1 AND Nn > 1
             AND (Qy - Sy*Sy/NULLIF(Ny,0)) / NULLIF(Ny-1,0) > 0
             AND (Qn - Sn*Sn/NULLIF(Nn,0)) / NULLIF(Nn-1,0) > 0
        THEN
            ( (Sy / Ny) - (Sn / Nn) )
            /
            SQRT( ( (Qy - Sy*Sy/NULLIF(Ny,0)) / (Ny - 1) ) / Ny
                + ( (Qn - Sn*Sn/NULLIF(Nn,0)) / (Nn - 1) ) / Nn )
    END                                                                                AS tscore
FROM agg;