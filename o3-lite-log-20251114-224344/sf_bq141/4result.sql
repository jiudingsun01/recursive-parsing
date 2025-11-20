WITH clinic AS (   /* 1.  KIRP patients that have a non-null clinical_stage */
    SELECT
        "case_barcode",
        "clinical_stage"
    FROM TCGA_HG38_DATA_V0.TCGA_BIOCLIN_V0.CLINICAL
    WHERE "disease_code" = 'KIRP'
      AND "clinical_stage" IS NOT NULL
), 
expr AS (          /* 2.  Gene-expression (HTSeq__FPKM_UQ) for MT-CO1/2/3 */
    SELECT
        "case_barcode",
        SUM(IFF("gene_name" = 'MT-CO1', "HTSeq__FPKM_UQ", 0)) AS mt_co1,
        SUM(IFF("gene_name" = 'MT-CO2', "HTSeq__FPKM_UQ", 0)) AS mt_co2,
        SUM(IFF("gene_name" = 'MT-CO3', "HTSeq__FPKM_UQ", 0)) AS mt_co3
    FROM TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.RNASEQ_GENE_EXPRESSION
    WHERE "gene_name" IN ('MT-CO1','MT-CO2','MT-CO3')
    GROUP BY "case_barcode"
), 
patients AS (      /* 3.  Merge & random split using Snowflake HASH */
    SELECT
        c."case_barcode",
        c."clinical_stage",
        e.mt_co1,
        e.mt_co2,
        e.mt_co3,
        CASE 
            WHEN ABS(HASH(c."case_barcode")) % 10 < 9 THEN 'TRAIN' 
            ELSE 'TEST' 
        END AS dataset
    FROM clinic c
    JOIN expr e 
        ON e."case_barcode" = c."case_barcode"
), 
train_avg AS (     /* 4.  Stage-specific averages in training set */
    SELECT
        "clinical_stage",
        AVG(mt_co1) AS avg_mt_co1,
        AVG(mt_co2) AS avg_mt_co2,
        AVG(mt_co3) AS avg_mt_co3
    FROM patients
    WHERE dataset = 'TRAIN'
    GROUP BY "clinical_stage"
), 
test_dist AS (     /* 5.  Compute Euclidean distance to each stage centroid */
    SELECT
        t."case_barcode",
        s."clinical_stage"  AS stage_candidate,
        SQRT(  POWER(t.mt_co1 - s.avg_mt_co1, 2)
             + POWER(t.mt_co2 - s.avg_mt_co2, 2)
             + POWER(t.mt_co3 - s.avg_mt_co3, 2) ) AS distance
    FROM patients t
    CROSS JOIN train_avg s
    WHERE t.dataset = 'TEST'
), 
closest AS (       /* 6.  Pick nearest stage */
    SELECT
        "case_barcode",
        stage_candidate,
        ROW_NUMBER() OVER (PARTITION BY "case_barcode" ORDER BY distance ASC) AS rn
    FROM test_dist
)
SELECT
    "case_barcode",
    stage_candidate AS predicted_clinical_stage
FROM closest
WHERE rn = 1
ORDER BY "case_barcode";