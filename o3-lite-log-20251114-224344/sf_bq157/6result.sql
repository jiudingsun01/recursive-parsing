WITH
/* 1. LGG participants present in MC3 */
"MC3_LGG" AS (
    SELECT DISTINCT
        "ParticipantBarcode"
    FROM
        "PANCANCER_ATLAS_1"."PANCANCER_ATLAS_FILTERED"."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE
        "Study" = 'LGG'
),
/* 2. Participants with PASS TP53 mutation */
"MUT_TP53" AS (
    SELECT DISTINCT
        "ParticipantBarcode"
    FROM
        "PANCANCER_ATLAS_1"."PANCANCER_ATLAS_FILTERED"."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE
        "Study"        = 'LGG'
        AND "Hugo_Symbol" = 'TP53'
        AND "FILTER"      = 'PASS'
),
/* 3. Avg log10(normalized_count+1) of DRG2 per participant */
"DRG2_EXPR" AS (
    SELECT
        ge."ParticipantBarcode",
        AVG( LOG(10, ge."normalized_count" + 1) )  AS "avg_log_expr"
    FROM
        "PANCANCER_ATLAS_1"."PANCANCER_ATLAS_FILTERED"."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED"  ge
        JOIN "MC3_LGG" mc
          ON ge."ParticipantBarcode" = mc."ParticipantBarcode"
    WHERE
        ge."Study" = 'LGG'
        AND ge."Symbol" = 'DRG2'
    GROUP BY
        ge."ParticipantBarcode"
),
/* 4. Flag mutation status */
"DRG2_FLAG" AS (
    SELECT
        d."ParticipantBarcode",
        d."avg_log_expr",
        CASE WHEN m."ParticipantBarcode" IS NOT NULL THEN 1 ELSE 0 END AS "has_TP53_mut"
    FROM
        "DRG2_EXPR" d
        LEFT JOIN "MUT_TP53" m
          ON d."ParticipantBarcode" = m."ParticipantBarcode"
),
/* 5. Aggregate sums, squared sums, counts */
"AGG" AS (
    SELECT
        /* sums & counts for mutated group */
        SUM(CASE WHEN "has_TP53_mut" = 1 THEN "avg_log_expr"            ELSE 0 END)           AS "S_y",
        SUM(CASE WHEN "has_TP53_mut" = 1 THEN POWER("avg_log_expr", 2)  ELSE 0 END)           AS "Q_y",
        SUM(CASE WHEN "has_TP53_mut" = 1 THEN 1                         ELSE 0 END)           AS "N_y",
        /* sums & counts for non-mutated group */
        SUM(CASE WHEN "has_TP53_mut" = 0 THEN "avg_log_expr"            ELSE 0 END)           AS "S_n",
        SUM(CASE WHEN "has_TP53_mut" = 0 THEN POWER("avg_log_expr", 2)  ELSE 0 END)           AS "Q_n",
        SUM(CASE WHEN "has_TP53_mut" = 0 THEN 1                         ELSE 0 END)           AS "N_n"
    FROM
        "DRG2_FLAG"
)
/* 6. Compute means, variances, and Welch T-score */
SELECT
    "N_y"                                                   AS "Ny",
    "N_n"                                                   AS "Nn",
    ROUND( "S_y" / "N_y", 4 )                               AS "avg_y",
    ROUND( "S_n" / "N_n", 4 )                               AS "avg_n",
    ROUND(
        ( ("S_y"/"N_y") - ("S_n"/"N_n") )
        /
        SQRT(
            ( ( "Q_y" - POWER("S_y",2)/"N_y" ) / NULLIF("N_y" - 1,0) ) / "N_y"
            +
            ( ( "Q_n" - POWER("S_n",2)/"N_n" ) / NULLIF("N_n" - 1,0) ) / "N_n"
        )
    , 4 )                                                   AS "Tscore"
FROM
    "AGG";