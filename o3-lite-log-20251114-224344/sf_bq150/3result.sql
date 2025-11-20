WITH expr AS (                               /* 1. TP53 expression (log10) in TCGA-BRCA */
    SELECT
        "sample_barcode"                         AS SAMPLE_BARCODE,
        LOG(10, "normalized_count")              AS LOG_EXPR
    FROM TCGA_HG19_DATA_V0.TCGA_HG19_DATA_V0."RNASEQ_GENE_EXPRESSION_UNC_RSEM"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "HGNC_gene_symbol"   = 'TP53'
      AND "normalized_count"  > 0
), 
mut AS (                                        /* 2. TP53 mutation type per tumor sample */
    SELECT
        "sample_barcode_tumor"                  AS SAMPLE_BARCODE,
        MIN("Variant_Classification")           AS MUTATION_TYPE      -- one label per sample
    FROM TCGA_HG19_DATA_V0.TCGA_HG19_DATA_V0."SOMATIC_MUTATION_MC3"
    WHERE "project_short_name" = 'TCGA-BRCA'
      AND "Hugo_Symbol"        = 'TP53'
    GROUP BY "sample_barcode_tumor"
),
combined AS (                                   /* 3. Merge expression & mutation data */
    SELECT
        e.SAMPLE_BARCODE,
        e.LOG_EXPR,
        COALESCE(m.MUTATION_TYPE, 'Wild_Type')  AS MUTATION_TYPE
    FROM expr e
    LEFT JOIN mut m
           ON e.SAMPLE_BARCODE = m.SAMPLE_BARCODE
),
group_stats AS (                                /* 4. Stats per mutation type */
    SELECT
        MUTATION_TYPE,
        COUNT(*)        AS N_G,
        AVG(LOG_EXPR)   AS MEAN_G
    FROM combined
    GROUP BY MUTATION_TYPE
),
grand AS (                                      /* 5. Grand totals */
    SELECT
        COUNT(*)        AS N,
        AVG(LOG_EXPR)   AS GRAND_MEAN
    FROM combined
),
ssb AS (                                        /* 6. Sum of Squares Between groups */
    SELECT
        SUM(gs.N_G * POWER(gs.MEAN_G - g.GRAND_MEAN, 2)) AS SSB
    FROM group_stats gs
    CROSS JOIN grand g
),
ssw AS (                                        /* 7. Sum of Squares Within groups */
    SELECT
        SUM(POWER(c.LOG_EXPR - gs.MEAN_G, 2)) AS SSW
    FROM combined c
    JOIN group_stats gs
      ON c.MUTATION_TYPE = gs.MUTATION_TYPE
),
counts AS (                                     /* 8. Number of mutation categories */
    SELECT COUNT(*) AS K FROM group_stats
)
SELECT
    g.N                                                      AS "total_samples",
    c.K                                                      AS "num_mutation_types",
    ROUND(s_b.SSB / (c.K - 1), 4)                            AS "mean_square_between",
    ROUND(s_w.SSW / (g.N - c.K), 4)                          AS "mean_square_within",
    ROUND( (s_b.SSB / (c.K - 1)) / (s_w.SSW / (g.N - c.K))
           , 4)                                              AS "F_statistic"
FROM grand  g
CROSS JOIN ssb   s_b
CROSS JOIN ssw   s_w
CROSS JOIN counts c;