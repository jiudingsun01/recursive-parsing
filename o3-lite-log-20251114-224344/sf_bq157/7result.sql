WITH lgg_samples AS (                -- LGG patients represented in mutation table
    SELECT DISTINCT "ParticipantBarcode"
    FROM "PANCANCER_ATLAS_1"."PANCANCER_ATLAS_FILTERED"."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'LGG'
),
tp53_mut AS (                        -- LGG patients with PASS TP53 mutation
    SELECT DISTINCT "ParticipantBarcode"
    FROM "PANCANCER_ATLAS_1"."PANCANCER_ATLAS_FILTERED"."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study"       = 'LGG'
      AND "Hugo_Symbol" = 'TP53'
      AND "FILTER"      = 'PASS'
),
expr AS (                            -- Mean log10(normalized_count+1) of DRG2 per patient
    SELECT
        e."ParticipantBarcode",
        AVG( LOG(10, e."normalized_count" + 1) ) AS avg_log_expr
    FROM "PANCANCER_ATLAS_1"."PANCANCER_ATLAS_FILTERED"."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED" e
    JOIN lgg_samples ls
      ON e."ParticipantBarcode" = ls."ParticipantBarcode"
    WHERE e."Study"  = 'LGG'
      AND e."Symbol" = 'DRG2'
    GROUP BY e."ParticipantBarcode"
),
expr_with_status AS (                -- flag TP53 mutation status
    SELECT
        ex."ParticipantBarcode",
        ex.avg_log_expr,
        CASE WHEN tm."ParticipantBarcode" IS NOT NULL THEN 'YES' ELSE 'NO' END AS mutation_status
    FROM expr ex
    LEFT JOIN tp53_mut tm
      ON ex."ParticipantBarcode" = tm."ParticipantBarcode"
),
aggr AS (                             -- sums and counts by mutation status
    SELECT
        SUM( CASE WHEN mutation_status = 'YES' THEN avg_log_expr END )                   AS sum_y,
        SUM( CASE WHEN mutation_status = 'YES' THEN POWER(avg_log_expr,2) END )          AS sumsq_y,
        SUM( CASE WHEN mutation_status = 'YES' THEN 1 ELSE 0 END )                       AS Ny,
        SUM( CASE WHEN mutation_status = 'NO'  THEN avg_log_expr END )                   AS sum_n,
        SUM( CASE WHEN mutation_status = 'NO'  THEN POWER(avg_log_expr,2) END )          AS sumsq_n,
        SUM( CASE WHEN mutation_status = 'NO'  THEN 1 ELSE 0 END )                       AS Nn
    FROM expr_with_status
),
stats AS (                             -- compute means and variances
    SELECT
        Ny,
        Nn,
        sum_y / Ny                                           AS avg_y,
        sum_n / Nn                                           AS avg_n,
        (sumsq_y - (sum_y * sum_y)/Ny) / (Ny - 1)            AS var_y,
        (sumsq_n - (sum_n * sum_n)/Nn) / (Nn - 1)            AS var_n
    FROM aggr
)
SELECT
    Ny,
    Nn,
    ROUND(avg_y, 4) AS avg_y,
    ROUND(avg_n, 4) AS avg_n,
    ROUND( (avg_y - avg_n) / SQRT( (var_y/ Ny) + (var_n/ Nn) ), 4 ) AS tscore
FROM stats
WHERE var_y > 0
  AND var_n > 0
  AND Ny > 1
  AND Nn > 1;