WITH clinical_patients AS (        -- 1.  KIRP cases with known clinical stage
    SELECT DISTINCT 
           "case_barcode",
           "clinical_stage"
    FROM   TCGA_HG38_DATA_V0.TCGA_BIOCLIN_V0.CLINICAL
    WHERE  "disease_code" = 'KIRP'
      AND  "clinical_stage" IS NOT NULL
), 

expr_raw AS (                      -- 2.  Expression for three MT-CO genes
    SELECT 
        "case_barcode",
        "gene_name",
        AVG("HTSeq__FPKM_UQ") AS expr
    FROM   TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.RNASEQ_GENE_EXPRESSION
    WHERE  "project_short_name" = 'TCGA-KIRP'
       AND "gene_name" IN ('MT-CO1','MT-CO2','MT-CO3')
    GROUP BY "case_barcode","gene_name"
),

expr_pivot AS (                    -- 3.  Pivot: one row per patient
    SELECT 
        "case_barcode",
        MAX(CASE WHEN "gene_name"='MT-CO1' THEN expr END) AS "MT_CO1",
        MAX(CASE WHEN "gene_name"='MT-CO2' THEN expr END) AS "MT_CO2",
        MAX(CASE WHEN "gene_name"='MT-CO3' THEN expr END) AS "MT_CO3"
    FROM   expr_raw
    GROUP BY "case_barcode"
),

data AS (                          -- 4.  Combine & deterministic 90/10 split
    SELECT 
        c."case_barcode",
        c."clinical_stage",
        e."MT_CO1",
        e."MT_CO2",
        e."MT_CO3",
        MOD(ABS(HASH(c."case_barcode")),10) AS hash_mod   -- 0-8 → train, 9 → test
    FROM   clinical_patients  c
    JOIN   expr_pivot        e  ON c."case_barcode" = e."case_barcode"
),

train AS (                         -- 5.  Training set
    SELECT * FROM data WHERE hash_mod < 9
),

test AS (                          -- 6.  Test set
    SELECT * FROM data WHERE hash_mod = 9
),

stage_avgs AS (                    -- 7.  Mean expression per clinical stage
    SELECT 
        "clinical_stage",
        AVG("MT_CO1") AS avg_mt_co1,
        AVG("MT_CO2") AS avg_mt_co2,
        AVG("MT_CO3") AS avg_mt_co3
    FROM   train
    GROUP BY "clinical_stage"
),

distance_calc AS (                 -- 8.  Distances of test patients to stage centroids
    SELECT 
        t."case_barcode",
        s."clinical_stage"               AS stage_candidate,
        SQRT( POWER(t."MT_CO1" - s.avg_mt_co1,2)
            + POWER(t."MT_CO2" - s.avg_mt_co2,2)
            + POWER(t."MT_CO3" - s.avg_mt_co3,2) )  AS dist
    FROM   test t
    CROSS JOIN stage_avgs s
),

predictions AS (                   -- 9.  Assign closest stage
    SELECT 
        "case_barcode",
        stage_candidate AS predicted_stage,
        dist,
        ROW_NUMBER() OVER (PARTITION BY "case_barcode" ORDER BY dist) AS rn
    FROM distance_calc
)

-- 10.  Final output
SELECT 
       "case_barcode",
       predicted_stage AS "predicted_clinical_stage"
FROM   predictions
WHERE  rn = 1
ORDER BY "case_barcode";