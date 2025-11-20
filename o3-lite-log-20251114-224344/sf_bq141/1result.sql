WITH clinical AS (
    /* 1.  Patients with non-null clinical_stage in KIRP */
    SELECT DISTINCT 
           "case_barcode",
           "clinical_stage"
    FROM   TCGA_HG38_DATA_V0.TCGA_BIOCLIN_V0.CLINICAL
    WHERE  "disease_code" = 'KIRP'
      AND  "clinical_stage" IS NOT NULL
),
expr AS (
    /* 2.  Expression of MT-CO1/2/3 for selected patients */
    SELECT 
           r."case_barcode",
           r."gene_name",
           r."HTSeq__FPKM_UQ"
    FROM   TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0.RNASEQ_GENE_EXPRESSION r
    JOIN   clinical c
           ON r."case_barcode" = c."case_barcode"
    WHERE  r."gene_name" IN ('MT-CO1','MT-CO2','MT-CO3')
),
patient_expr AS (
    /* 3.  Pivot to one row per patient */
    SELECT 
           "case_barcode",
           AVG(CASE WHEN "gene_name"='MT-CO1' THEN "HTSeq__FPKM_UQ" END) AS mt_co1,
           AVG(CASE WHEN "gene_name"='MT-CO2' THEN "HTSeq__FPKM_UQ" END) AS mt_co2,
           AVG(CASE WHEN "gene_name"='MT-CO3' THEN "HTSeq__FPKM_UQ" END) AS mt_co3
    FROM   expr
    GROUP  BY "case_barcode"
),
combined AS (
    /* 4.  Attach clinical stage */
    SELECT p.*,
           c."clinical_stage"
    FROM   patient_expr p
    JOIN   clinical c
           ON p."case_barcode" = c."case_barcode"
),
split AS (
    /* 5.  Deterministic 90/10 split using HASH of case_barcode */
    SELECT *,
           MOD(ABS(HASH("case_barcode")),10) AS bucket
    FROM   combined
),
train AS (
    SELECT * FROM split WHERE bucket < 9   -- 90%
),
test AS (
    SELECT * FROM split WHERE bucket >= 9  -- 10%
),
stage_avgs AS (
    /* 6.  Compute stage centroids from training set */
    SELECT 
           "clinical_stage",
           AVG(mt_co1) AS avg_mt_co1,
           AVG(mt_co2) AS avg_mt_co2,
           AVG(mt_co3) AS avg_mt_co3
    FROM   train
    GROUP  BY "clinical_stage"
),
distances AS (
    /* 7.  Euclidean distances from each test patient to each stage centroid */
    SELECT 
           t."case_barcode",
           s."clinical_stage"                                                    AS stage_candidate,
           SQRT( POWER(t.mt_co1 - s.avg_mt_co1, 2)
               + POWER(t.mt_co2 - s.avg_mt_co2, 2)
               + POWER(t.mt_co3 - s.avg_mt_co3, 2) )                             AS distance
    FROM   test t
    CROSS  JOIN stage_avgs s
),
predicted AS (
    /* 8.  Choose nearest stage for each test patient */
    SELECT DISTINCT
           "case_barcode",
           FIRST_VALUE(stage_candidate) 
             OVER (PARTITION BY "case_barcode" ORDER BY distance ASC)            AS predicted_stage
    FROM   distances
)
SELECT 
       "case_barcode",
       predicted_stage AS "predicted_clinical_stage"
FROM   predicted
ORDER  BY "case_barcode";