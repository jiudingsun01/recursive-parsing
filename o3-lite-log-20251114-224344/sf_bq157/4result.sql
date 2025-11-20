WITH mc3_lgg AS (               -- LGG participants present in mutation table
    SELECT DISTINCT "ParticipantBarcode"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'LGG'
),

tp53_mut AS (                   -- LGG participants with TP53 PASS mutations
    SELECT DISTINCT "ParticipantBarcode"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'LGG'
      AND "Hugo_Symbol" = 'TP53'
      AND "FILTER" = 'PASS'
),

expr AS (                       -- Per-patient mean log10(normalized_count+1) for DRG2
    SELECT
        e."ParticipantBarcode",
        AVG( LOG(10, e."normalized_count" + 1) ) AS avg_expr
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."EBPP_ADJUSTPANCAN_ILLUMINAHISEQ_RNASEQV2_GENEXP_FILTERED" e
    JOIN mc3_lgg m
      ON e."ParticipantBarcode" = m."ParticipantBarcode"
    WHERE e."Study" = 'LGG'
      AND e."Symbol" = 'DRG2'
    GROUP BY e."ParticipantBarcode"
),

expr_status AS (                -- Attach mutation status
    SELECT
        ex."ParticipantBarcode",
        ex.avg_expr,
        CASE WHEN tp."ParticipantBarcode" IS NOT NULL THEN 'YES' ELSE 'NO' END AS mut_status
    FROM expr ex
    LEFT JOIN tp53_mut tp
      ON ex."ParticipantBarcode" = tp."ParticipantBarcode"
),

agg AS (                         -- Aggregate sums, sums of squares, counts
    SELECT
        SUM( CASE WHEN mut_status = 'YES' THEN avg_expr            ELSE 0 END) AS sy,
        SUM( CASE WHEN mut_status = 'YES' THEN avg_expr*avg_expr   ELSE 0 END) AS qy,
        COUNT_IF(mut_status = 'YES')                                           AS ny,
        SUM( CASE WHEN mut_status = 'NO'  THEN avg_expr            ELSE 0 END) AS sn,
        SUM( CASE WHEN mut_status = 'NO'  THEN avg_expr*avg_expr   ELSE 0 END) AS qn,
        COUNT_IF(mut_status = 'NO')                                            AS nn
    FROM expr_status
)

SELECT
    ny                                                      AS "Ny",
    nn                                                      AS "Nn",
    ROUND(avg_y, 4)                                         AS "avg_y",
    ROUND(avg_n, 4)                                         AS "avg_n",
    ROUND( (avg_y - avg_n) / SQRT( (var_y/ny) + (var_n/nn) ), 4 ) AS "Tscore"
FROM (
    SELECT
        ny,
        nn,
        sy / ny                                             AS avg_y,
        sn / nn                                             AS avg_n,
        (qy - (sy*sy)/ny) / NULLIF(ny - 1, 0)               AS var_y,
        (qn - (sn*sn)/nn) / NULLIF(nn - 1, 0)               AS var_n
    FROM agg
);