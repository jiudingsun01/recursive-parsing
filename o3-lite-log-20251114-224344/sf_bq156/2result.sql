WITH mutated AS (  -- LGG participants with at least one PASS TP53 mutation
    SELECT DISTINCT "ParticipantBarcode"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'LGG'
      AND "Hugo_Symbol" = 'TP53'
      AND "FILTER" = 'PASS'
),
expr AS (          -- average log10(expression+1) of DRG2 per participant
    SELECT
        "ParticipantBarcode",
        AVG(LOG("normalized_count" + 1, 10)) AS expr_value   -- base-10 log
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED"
    WHERE "Study" = 'LGG'
      AND "Symbol" = 'DRG2'
    GROUP BY "ParticipantBarcode"
),
expr_mut_status AS (  -- label participants as mutated (1) or non-mutated (0)
    SELECT
        expr.expr_value,
        CASE WHEN mutated."ParticipantBarcode" IS NOT NULL THEN 1 ELSE 0 END AS is_mut
    FROM expr
    LEFT JOIN mutated
      ON expr."ParticipantBarcode" = mutated."ParticipantBarcode"
),
agg AS (  -- aggregate counts and sums
    SELECT
        SUM(CASE WHEN is_mut = 1 THEN 1 ELSE 0 END)                                AS Ny,
        SUM(CASE WHEN is_mut = 1 THEN expr_value ELSE 0 END)                       AS Sy,
        SUM(CASE WHEN is_mut = 1 THEN expr_value * expr_value ELSE 0 END)          AS Qy,
        SUM(CASE WHEN is_mut = 0 THEN 1 ELSE 0 END)                                AS Nn,
        SUM(CASE WHEN is_mut = 0 THEN expr_value ELSE 0 END)                       AS Sn,
        SUM(CASE WHEN is_mut = 0 THEN expr_value * expr_value ELSE 0 END)          AS Qn
    FROM expr_mut_status
),
stats AS ( -- compute means and variances
    SELECT
        Ny,
        Nn,
        Sy / Ny                                                   AS gy,
        Sn / Nn                                                   AS gn,
        (Qy - Sy * Sy / Ny) / (Ny - 1)                            AS vary,
        (Qn - Sn * Sn / Nn) / (Nn - 1)                            AS varn
    FROM agg
)
SELECT
    ROUND( (gy - gn) / SQRT(vary / Ny + varn / Nn), 2) AS "t_score"
FROM stats
WHERE Ny >= 10
  AND Nn >= 10
  AND vary > 0
  AND varn > 0;