WITH mutation_samples AS (           -- all LGG participants having mutation data
    SELECT DISTINCT
        "ParticipantBarcode"
    FROM "PANCANCER_ATLAS_1"."PANCANCER_ATLAS_FILTERED"."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'LGG'
), 

tp53_mutated AS (                     -- LGG participants with TP53 mutation (FILTER = 'PASS')
    SELECT DISTINCT
        "ParticipantBarcode"
    FROM "PANCANCER_ATLAS_1"."PANCANCER_ATLAS_FILTERED"."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study"       = 'LGG'
      AND "Hugo_Symbol" = 'TP53'
      AND "FILTER"      = 'PASS'
),

expr_per_patient AS (                 -- average log10(normalized_count+1) of DRG2 per participant
    SELECT
        e."ParticipantBarcode",
        AVG( LOG(10, e."normalized_count" + 1) ) AS "avg_log_expr"
    FROM "PANCANCER_ATLAS_1"."PANCANCER_ATLAS_FILTERED"."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED" e
    JOIN mutation_samples ms
      ON e."ParticipantBarcode" = ms."ParticipantBarcode"
    WHERE e."Study"  = 'LGG'
      AND e."Symbol" = 'DRG2'
    GROUP BY e."ParticipantBarcode"
),

expr_flagged AS (                     -- mark participants as mutated (1) or not (0)
    SELECT
        ep."ParticipantBarcode",
        ep."avg_log_expr",
        CASE WHEN tm."ParticipantBarcode" IS NOT NULL THEN 1 ELSE 0 END AS "mutated"
    FROM expr_per_patient ep
    LEFT JOIN tp53_mutated tm
      ON ep."ParticipantBarcode" = tm."ParticipantBarcode"
)

SELECT
    /* counts per group */
    SUM(CASE WHEN "mutated" = 1 THEN 1 ELSE 0 END)                                            AS "Ny",
    SUM(CASE WHEN "mutated" = 0 THEN 1 ELSE 0 END)                                            AS "Nn",
    /* means per group */
    AVG(CASE WHEN "mutated" = 1 THEN "avg_log_expr" END)                                      AS "avg_y",
    AVG(CASE WHEN "mutated" = 0 THEN "avg_log_expr" END)                                      AS "avg_n",
    /* Welch's t-score */
    (   AVG(CASE WHEN "mutated" = 1 THEN "avg_log_expr" END)
      - AVG(CASE WHEN "mutated" = 0 THEN "avg_log_expr" END) )
    /
    SQRT(
          VAR_SAMP(CASE WHEN "mutated" = 1 THEN "avg_log_expr" END)
          / NULLIF(SUM(CASE WHEN "mutated" = 1 THEN 1 ELSE 0 END), 0)
        + VAR_SAMP(CASE WHEN "mutated" = 0 THEN "avg_log_expr" END)
          / NULLIF(SUM(CASE WHEN "mutated" = 0 THEN 1 ELSE 0 END), 0)
    )                                                                                         AS "tscore"
FROM expr_flagged;