WITH
/*------------------------------------------------------------------
1.  Average IGF2 expression ( log10( normalized_count + 1) ) per
    participant
------------------------------------------------------------------*/
expr_pp AS (
    SELECT
        UPPER("ParticipantBarcode")                AS patient_barcode,
        AVG( LOG(10, "normalized_count" + 1) )     AS avg_expr
    FROM
        PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED
    WHERE
        "Symbol" = 'IGF2'
        AND "normalized_count" IS NOT NULL
    GROUP BY
        UPPER("ParticipantBarcode")
),
/*------------------------------------------------------------------
2.  Attach ICD-O-3 histology code and filter unwanted codes
------------------------------------------------------------------*/
expr_clin AS (
    SELECT
        e.patient_barcode,
        c."icd_o_3_histology"     AS histology,
        e.avg_expr
    FROM
        expr_pp  e
        JOIN PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED.CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED c
          ON UPPER(c."bcr_patient_barcode") = e.patient_barcode
    WHERE
        NOT REGEXP_LIKE(c."icd_o_3_histology", '^\\[.*\\]$')
),
/*------------------------------------------------------------------
3.  Rank patients by expression (ties keep same rank)
------------------------------------------------------------------*/
ranked AS (
    SELECT
        patient_barcode,
        histology,
        avg_expr,
        RANK() OVER (ORDER BY avg_expr) AS rnk
    FROM
        expr_clin
),
/*------------------------------------------------------------------
4.  Per-group aggregates
------------------------------------------------------------------*/
grp AS (
    SELECT
        histology,
        COUNT(*)                AS n_i,
        SUM(rnk)                AS S_i,
        SUM(rnk * rnk)          AS Q_i
    FROM
        ranked
    GROUP BY
        histology
    HAVING
        COUNT(*) > 1                 -- keep groups with >1 patient
),
/*------------------------------------------------------------------
5.  Totals for Kruskal-Wallis formula
------------------------------------------------------------------*/
tot AS (
    SELECT
        SUM(n_i)                          AS N,
        COUNT(*)                          AS g,
        SUM(S_i)                          AS sumS,
        SUM(Q_i)                          AS sumQ,
        SUM( (S_i * S_i) / n_i )          AS sumS2_div_n
    FROM
        grp
)
/*------------------------------------------------------------------
6.  Final result
------------------------------------------------------------------*/
SELECT
    g                                   AS num_groups,
    N                                   AS total_samples,
    ROUND(
        ( (N - 1) * ( sumS2_div_n - (sumS * sumS) / N ) )
        / NULLIF( ( sumQ - (sumS * sumS) / N ), 0 )
    , 4)                                AS H_score
FROM
    tot
ORDER BY
    H_score DESC;