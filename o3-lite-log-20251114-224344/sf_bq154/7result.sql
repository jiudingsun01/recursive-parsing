WITH
/*----------------------------------------------------------
1)  IGF2 expression for every participant
    – use LOG(base 10) of (normalized_count + 1)
----------------------------------------------------------*/
expr AS (
    SELECT
        "ParticipantBarcode"                           AS participant,
        LOG("normalized_count" + 1, 10)                AS log_expr
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED
    WHERE "Symbol" = 'IGF2'
      AND "normalized_count" IS NOT NULL
),

/*----------------------------------------------------------
2)  Average expression per participant (in case of replicates)
----------------------------------------------------------*/
expr_avg AS (
    SELECT
        participant,
        AVG(log_expr) AS log_expr
    FROM expr
    GROUP BY participant
),

/*----------------------------------------------------------
3)  Clinical data with histology, excluding bracket-only codes
----------------------------------------------------------*/
clin AS (
    SELECT
        "bcr_patient_barcode" AS participant,
        "icd_o_3_histology"   AS histology
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED
    WHERE NOT REGEXP_LIKE("icd_o_3_histology", '^\\[.*\\]$')
),

/*----------------------------------------------------------
4)  Join expression & clinical; keep participants present in both
----------------------------------------------------------*/
joined AS (
    SELECT
        e.participant,
        c.histology,
        e.log_expr
    FROM expr_avg e
    JOIN clin c
      ON e.participant = c.participant
),

/*----------------------------------------------------------
5)  Retain only histology groups having >1 participant
----------------------------------------------------------*/
valid AS (
    SELECT *
    FROM joined
    QUALIFY COUNT(*) OVER (PARTITION BY histology) > 1
),

/*----------------------------------------------------------
6)  Assign average ranks (ties receive average rank)
----------------------------------------------------------*/
rnk AS (
    SELECT
        participant,
        histology,
        log_expr,
        (MIN(rn) OVER (PARTITION BY log_expr)
         + MAX(rn) OVER (PARTITION BY log_expr)) / 2.0 AS avg_rank
    FROM (
        SELECT
            participant,
            histology,
            log_expr,
            ROW_NUMBER() OVER (ORDER BY log_expr) AS rn
        FROM valid
    )
),

/*----------------------------------------------------------
7)  Compute S_i, Q_i, n_i for each group
----------------------------------------------------------*/
grp_stats AS (
    SELECT
        histology,
        COUNT(*)                    AS n_i,
        SUM(avg_rank)               AS S_i,
        SUM(POWER(avg_rank, 2))     AS Q_i
    FROM rnk
    GROUP BY histology
),

/*----------------------------------------------------------
8)  Aggregate totals needed for Kruskal–Wallis H
----------------------------------------------------------*/
agg AS (
    SELECT
        SUM(n_i)                          AS N,
        SUM(S_i)                          AS sum_S,
        SUM(Q_i)                          AS sum_Q,
        SUM(POWER(S_i, 2) / n_i)          AS sum_S2_div_n
    FROM grp_stats
)

/*----------------------------------------------------------
9)  Final output
----------------------------------------------------------*/
SELECT
    (SELECT COUNT(*) FROM grp_stats)                                            AS total_groups,
    N                                                                           AS total_samples,
    ROUND(
        (N - 1) * (sum_S2_div_n - POWER(sum_S, 2) / N)
        / NULLIF(sum_Q - POWER(sum_S, 2) / N, 0)
    , 4)                                                                        AS kruskal_wallis_h
FROM agg
ORDER BY kruskal_wallis_h DESC;