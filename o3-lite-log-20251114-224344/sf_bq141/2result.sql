WITH patients AS (  -- 1.  KIRP cases that have a clinical stage
    SELECT DISTINCT 
           c."case_barcode",
           c."clinical_stage"
    FROM   TCGA_HG38_DATA_V0.TCGA_BIOCLIN_V0."CLINICAL" AS c
    WHERE  c."disease_code"   = 'KIRP'
      AND  c."clinical_stage" IS NOT NULL
), 
expr AS (          -- 2.  Expression rows for the three MT-CO* genes
    SELECT 
           r."case_barcode",
           r."gene_name",
           r."HTSeq__FPKM_UQ"
    FROM   TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0."RNASEQ_GENE_EXPRESSION" AS r
    WHERE  r."gene_name" IN ('MT-CO3','MT-CO1','MT-CO2')
), 
patient_expr AS (  -- 3.  One row per patient with the 3 gene-level means
    SELECT 
        p."case_barcode",
        p."clinical_stage",
        AVG(CASE WHEN e."gene_name" = 'MT-CO1' THEN e."HTSeq__FPKM_UQ" END) AS "MT_CO1",
        AVG(CASE WHEN e."gene_name" = 'MT-CO2' THEN e."HTSeq__FPKM_UQ" END) AS "MT_CO2",
        AVG(CASE WHEN e."gene_name" = 'MT-CO3' THEN e."HTSeq__FPKM_UQ" END) AS "MT_CO3"
    FROM   patients  AS p
    JOIN   expr      AS e
           ON p."case_barcode" = e."case_barcode"
    GROUP  BY p."case_barcode", p."clinical_stage"
), 
hashed AS (        -- 4.  Deterministic hash to split 90/10
    SELECT *,
           MOD(ABS(HASH("case_barcode")),100) AS hash_bucket
    FROM   patient_expr
), 
train AS (         -- 5.  90 % training set
    SELECT * 
    FROM   hashed 
    WHERE  hash_bucket < 90
), 
stage_avgs AS (    -- 6.  Stage-specific average expression in training set
    SELECT 
        "clinical_stage",
        AVG("MT_CO1") AS "avg_CO1",
        AVG("MT_CO2") AS "avg_CO2",
        AVG("MT_CO3") AS "avg_CO3"
    FROM   train
    GROUP  BY "clinical_stage"
), 
test AS (          -- 7.  10 % test set
    SELECT * 
    FROM   hashed 
    WHERE  hash_bucket >= 90
), 
distances AS (     -- 8.  Euclidean distance from each test case to each stage centroid
    SELECT 
        t."case_barcode",
        s."clinical_stage"                                        AS stage_candidate,
        SQRT(  POWER(t."MT_CO1" - s."avg_CO1",2)
             + POWER(t."MT_CO2" - s."avg_CO2",2)
             + POWER(t."MT_CO3" - s."avg_CO3",2) )               AS distance
    FROM   test t
    CROSS  JOIN stage_avgs s
), 
ranked AS (        -- 9.  Pick nearest stage per patient
    SELECT 
        d."case_barcode",
        d.stage_candidate,
        d.distance,
        ROW_NUMBER() OVER (PARTITION BY d."case_barcode" ORDER BY d.distance ASC) AS rn
    FROM   distances d
)
-- 10.  Final output: predicted stage for each test patient
SELECT 
    r."case_barcode",
    r.stage_candidate AS "predicted_clinical_stage"
FROM   ranked r
WHERE  r.rn = 1
ORDER  BY r."case_barcode";