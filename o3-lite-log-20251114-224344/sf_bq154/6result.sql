WITH
/* 1.  IGF2 expression per patient: log10(normalized_count + 1) averaged */
IGF2_EXPR AS (
    SELECT
        "ParticipantBarcode"                        AS "patient_barcode",
        AVG( LOG(10, "normalized_count" + 1) )      AS "expr_log"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED"
    WHERE "Symbol" = 'IGF2'
      AND "normalized_count" IS NOT NULL
    GROUP BY "ParticipantBarcode"
),
/* 2.  LGG clinical data, excluding [bracketed] histology codes */
LGG_CLIN AS (
    SELECT
        "bcr_patient_barcode"   AS "patient_barcode",
        "icd_o_3_histology"     AS "histology"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE UPPER("disease_code") = 'LGG'
      AND "icd_o_3_histology" IS NOT NULL
      AND NOT REGEXP_LIKE("icd_o_3_histology", '^\\[.*\\]$')
),
/* 3.  Merge expression with clinical */
MERGED AS (
    SELECT
        c."patient_barcode",
        c."histology",
        e."expr_log"
    FROM LGG_CLIN c
    JOIN IGF2_EXPR e
      ON c."patient_barcode" = e."patient_barcode"
),
/* 4.  Keep histology groups with >1 patient */
FILTERED AS (
    SELECT
        m.*,
        COUNT(*) OVER (PARTITION BY m."histology") AS "grp_size"
    FROM MERGED m
),
SAMPLES AS (
    SELECT *
    FROM FILTERED
    WHERE "grp_size" > 1
),
/* 5.  Assign average (mid) ranks to expression values */
RANKED AS (
    SELECT
        s.*,
        RANK()  OVER (ORDER BY s."expr_log")                AS "r_min",
        COUNT(*) OVER (PARTITION BY s."expr_log")           AS "tie_cnt"
    FROM SAMPLES s
),
RANKED_AVG AS (
    SELECT
        "patient_barcode",
        "histology",
        "expr_log",
        ("r_min" + ( "tie_cnt" - 1 ) / 2.0 )                AS "avg_rank"
    FROM RANKED
),
/* 6.  Compute S_i and Q_i per histology group */
GROUP_STATS AS (
    SELECT
        "histology",
        COUNT(*)                            AS "n_i",
        SUM("avg_rank")                     AS "S_i",
        SUM(POWER("avg_rank", 2))           AS "Q_i"
    FROM RANKED_AVG
    GROUP BY "histology"
),
/* 7.  Overall totals */
OVERALL AS (
    SELECT
        SUM("n_i")          AS "N",
        SUM("S_i")          AS "sum_S",
        SUM("Q_i")          AS "sum_Q"
    FROM GROUP_STATS
),
/* 8.  Kruskal-Wallis H statistic */
H_STAT AS (
    SELECT
        (o."N" - 1) * 
        ( (SELECT SUM( POWER(gs."S_i", 2) / gs."n_i") FROM GROUP_STATS gs) - POWER(o."sum_S", 2) / o."N" )
        /
        ( o."sum_Q" - POWER(o."sum_S", 2) / o."N" )          AS "H_score",
        (SELECT COUNT(*) FROM GROUP_STATS)                   AS "num_groups",
        o."N"                                                AS "total_samples"
    FROM OVERALL o
)
SELECT
    "num_groups",
    "total_samples",
    ROUND("H_score", 4) AS "kruskal_wallis_H"
FROM H_STAT
ORDER BY "kruskal_wallis_H" DESC;