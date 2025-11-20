WITH kirp_cases AS (            -- 1. KIRP patients with non-null clinical stage
    SELECT DISTINCT 
           "case_barcode",
           "clinical_stage"
    FROM   TCGA_HG38_DATA_V0.TCGA_BIOCLIN_V0.CLINICAL
    WHERE  "disease_code"   = 'KIRP'
      AND  "clinical_stage" IS NOT NULL
),  
gene_exp AS (                   -- 2. FPKM-UQ for the three genes
    SELECT 
           "case_barcode",
           "gene_name",
           AVG("HTSeq__FPKM_UQ") AS "fpkm_uq"
    FROM   TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.RNASEQ_GENE_EXPRESSION
    WHERE  "gene_name" IN ('MT-CO3','MT-CO1','MT-CO2')
    GROUP  BY "case_barcode","gene_name"
),  
pivoted AS (                    -- 3. One row per case with three gene columns
    SELECT 
           c."case_barcode",
           c."clinical_stage",
           COALESCE(MAX(CASE WHEN g."gene_name"='MT-CO3' THEN g."fpkm_uq" END),0) AS "mt_co3",
           COALESCE(MAX(CASE WHEN g."gene_name"='MT-CO1' THEN g."fpkm_uq" END),0) AS "mt_co1",
           COALESCE(MAX(CASE WHEN g."gene_name"='MT-CO2' THEN g."fpkm_uq" END),0) AS "mt_co2"
    FROM   kirp_cases c
    LEFT JOIN gene_exp g 
           ON c."case_barcode" = g."case_barcode"
    GROUP  BY c."case_barcode", c."clinical_stage"
),  
split AS (                      -- 4. Deterministic 90/10 split using HASH
    SELECT *,
           MOD(ABS(HASH("case_barcode")),10) AS "bucket"
    FROM   pivoted
),  
train AS (
    SELECT * FROM split WHERE "bucket" < 9          -- 90 %
),  
test AS (
    SELECT * FROM split WHERE "bucket" >= 9         -- 10 %
),  
centroids AS (                  -- 5. Stage-specific average expressions
    SELECT 
           "clinical_stage",
           AVG("mt_co3") AS "avg_co3",
           AVG("mt_co1") AS "avg_co1",
           AVG("mt_co2") AS "avg_co2"
    FROM   train
    GROUP  BY "clinical_stage"
),  
dists AS (                      -- 6. Euclidean distance of each test case to centroids
    SELECT 
           t."case_barcode",
           s."clinical_stage",
           SQRT( POWER(t."mt_co3" - s."avg_co3",2) +
                 POWER(t."mt_co1" - s."avg_co1",2) +
                 POWER(t."mt_co2" - s."avg_co2",2) ) AS "dist"
    FROM   test t
    CROSS JOIN centroids s
),  
closest AS (                    -- 7. Pick nearest stage for each test case
    SELECT 
           "case_barcode",
           "clinical_stage",
           ROW_NUMBER() OVER (PARTITION BY "case_barcode" ORDER BY "dist") AS rn
    FROM   dists
)
-- 8. Final predicted stage per patient in test set
SELECT 
       "case_barcode",
       "clinical_stage" AS "predicted_clinical_stage"
FROM   closest
WHERE  rn = 1
ORDER  BY "case_barcode";