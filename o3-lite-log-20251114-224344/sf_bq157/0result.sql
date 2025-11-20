WITH
-- 1) LGG participants present in mutation table
"LGG_MUTATION_PARTICIPANTS" AS (
    SELECT DISTINCT
        "ParticipantBarcode"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'LGG'
),

-- 2) DRG2 expression: log10(normalized_count + 1)
"DRG2_EXPR" AS (
    SELECT
        e."ParticipantBarcode",
        LOG(10, e."normalized_count" + 1) AS "log_expr"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED" e
    JOIN "LGG_MUTATION_PARTICIPANTS" p
      ON e."ParticipantBarcode" = p."ParticipantBarcode"
    WHERE e."Study" = 'LGG'
      AND e."Symbol" = 'DRG2'
),

-- 3) Average DRG2 expression per participant
"DRG2_EXPR_BY_PATIENT" AS (
    SELECT
        "ParticipantBarcode",
        AVG("log_expr") AS "avg_log_expr"
    FROM "DRG2_EXPR"
    GROUP BY "ParticipantBarcode"
),

-- 4) LGG participants with TP53 PASS mutations
"TP53_MUTATED" AS (
    SELECT DISTINCT
        "ParticipantBarcode"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'LGG'
      AND "Hugo_Symbol" = 'TP53'
      AND "FILTER" = 'PASS'
),

-- 5) Combine expression with TP53 status
"COMBINED" AS (
    SELECT
        e."ParticipantBarcode",
        e."avg_log_expr",
        CASE WHEN m."ParticipantBarcode" IS NOT NULL THEN 'YES' ELSE 'NO' END AS "TP53_MUT"
    FROM "DRG2_EXPR_BY_PATIENT" e
    LEFT JOIN "TP53_MUTATED" m
      ON e."ParticipantBarcode" = m."ParticipantBarcode"
),

-- 6) Aggregate sums for Welch’s T-test
"AGG" AS (
    SELECT
        SUM(CASE WHEN "TP53_MUT" = 'YES' THEN 1 ELSE 0 END)                               AS "Ny",
        SUM(CASE WHEN "TP53_MUT" = 'NO'  THEN 1 ELSE 0 END)                               AS "Nn",
        SUM(CASE WHEN "TP53_MUT" = 'YES' THEN "avg_log_expr"         ELSE 0 END)          AS "Sy",
        SUM(CASE WHEN "TP53_MUT" = 'NO'  THEN "avg_log_expr"         ELSE 0 END)          AS "Sn",
        SUM(CASE WHEN "TP53_MUT" = 'YES' THEN POWER("avg_log_expr",2) ELSE 0 END)         AS "Qy",
        SUM(CASE WHEN "TP53_MUT" = 'NO'  THEN POWER("avg_log_expr",2) ELSE 0 END)         AS "Qn"
    FROM "COMBINED"
),

-- 7) Calculate means, variances, and T-score
"T_SCORE" AS (
    SELECT
        "Ny",
        "Nn",
        "Sy" / NULLIF("Ny",0)                                                    AS "avg_y",
        "Sn" / NULLIF("Nn",0)                                                    AS "avg_n",
        CASE WHEN "Ny" > 1
             THEN ("Qy" - ("Sy" * "Sy")/NULLIF("Ny",0)) / ("Ny" - 1) END         AS "var_y",
        CASE WHEN "Nn" > 1
             THEN ("Qn" - ("Sn" * "Sn")/NULLIF("Nn",0)) / ("Nn" - 1) END         AS "var_n"
    FROM "AGG"
)
SELECT
    "Ny",
    "Nn",
    ROUND("avg_y", 4) AS "avg_y",
    ROUND("avg_n", 4) AS "avg_n",
    ROUND( ("avg_y" - "avg_n") / SQRT( ("var_y"/"Ny") + ("var_n"/"Nn") ), 4 ) AS "tscore"
FROM "T_SCORE";