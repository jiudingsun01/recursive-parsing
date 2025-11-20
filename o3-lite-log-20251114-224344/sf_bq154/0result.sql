WITH expr_per_patient AS (         /* 1.  IGF2 expression per patient (log10(norm_cnt+1) averaged across samples) */
    SELECT
        "ParticipantBarcode"                                 AS patient_barcode ,
        AVG( LOG(10, "normalized_count" + 1) )               AS gene_expr
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED"
    WHERE "Symbol" = 'IGF2'
      AND "normalized_count" IS NOT NULL
    GROUP BY "ParticipantBarcode"
),
clinical_lgg AS (             /* 2.  LGG patients with usable ICD-O-3 histology codes */
    SELECT
        "bcr_patient_barcode"               AS patient_barcode ,
        "icd_o_3_histology"                 AS histology_code
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE NOT REGEXP_LIKE("icd_o_3_histology", '^\\[.*\\]$')
      AND "icd_o_3_histology" IS NOT NULL
      AND UPPER("acronym") = 'LGG'          -- LGG cohort
),
joined AS (                   /* 3.  join expression with clinical info */
    SELECT
        c.histology_code ,
        e.gene_expr
    FROM clinical_lgg c
    JOIN expr_per_patient e
      ON c.patient_barcode = e.patient_barcode
),
valid_samples AS (            /* 4.  keep histology groups having >1 sample */
    SELECT *
    FROM (
        SELECT
            j.* ,
            COUNT(*) OVER (PARTITION BY histology_code) AS grp_size
        FROM joined j
    )
    WHERE grp_size > 1
),
ranked AS (                   /* 5.  rank gene expression across all patients */
    SELECT
        histology_code ,
        gene_expr ,
        RANK()  OVER (ORDER BY gene_expr)          AS rank_min ,
        COUNT(*) OVER (PARTITION BY gene_expr)     AS tie_cnt
    FROM valid_samples
),
ranked_avg AS (               /* 6.  compute average rank for ties */
    SELECT
        histology_code ,
        rank_min + (tie_cnt - 1) / 2.0             AS avg_rank
    FROM ranked
),
grp_stats AS (                /* 7.  S_i, Q_i, n_i per group */
    SELECT
        histology_code ,
        COUNT(*)                     AS n_i ,
        SUM(avg_rank)                AS S_i ,
        SUM(POWER(avg_rank, 2))      AS Q_i
    FROM ranked_avg
    GROUP BY histology_code
),
agg AS (                       /* 8.  aggregate quantities for H statistic */
    SELECT
        COUNT(*)                                   AS group_count ,
        SUM(n_i)                                   AS N ,
        SUM(S_i * S_i / n_i)                       AS sum_S2_over_n ,
        SUM(S_i)                                   AS sum_S ,
        SUM(Q_i)                                   AS sum_Q
    FROM grp_stats
),
kw AS (                        /* 9.  Kruskal–Wallis H score */
    SELECT
        group_count ,
        N AS sample_count ,
        ( (N - 1) * ( sum_S2_over_n - POWER(sum_S, 2) / N ) )
        / NULLIF( ( sum_Q - POWER(sum_S, 2) / N ), 0 )        AS h_score
    FROM agg
)
SELECT
    group_count        AS "TOTAL_GROUPS" ,
    sample_count       AS "TOTAL_SAMPLES" ,
    ROUND(h_score, 4)  AS "KRUSKAL_WALLIS_H_SCORE"
FROM kw
ORDER BY h_score DESC;