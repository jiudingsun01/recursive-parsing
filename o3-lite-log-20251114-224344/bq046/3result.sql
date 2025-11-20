-- Find TCGA-BRCA female cases (≤30 years old) that are NOT flagged in Annotations,
-- then list all their release-14 GDC file URLs
WITH

/* 1) patients that have disqualifying annotations */
annotated_cases AS (
  SELECT DISTINCT
         entity_barcode          AS case_barcode,
         category                AS categoryName,
         classification          AS classificationName
  FROM   `isb-cgc.TCGA_bioclin_v0.Annotations`
  WHERE  entity_type = 'Patient'
    AND ( category = 'History of unacceptable prior treatment related to a prior/other malignancy'
          OR classification = 'Redaction' )
),

/* 2) clinical BRCA females ≤30 yrs (30*365 days) */
clinical_cases AS (
  SELECT DISTINCT
         case_barcode,
         case_gdc_id,
         age_at_diagnosis,
         gender
  FROM   `isb-cgc.TCGA_bioclin_v0.Clinical`
  WHERE  disease_code        = 'BRCA'
    AND  gender              = 'FEMALE'
    AND  age_at_diagnosis IS NOT NULL
    AND  age_at_diagnosis   <= 30*365          -- ≤30 years old
),

/* 3) FULL JOIN the two sets; keep only rows with NO bad annotation */
eligible_cases AS (
  SELECT
         c.case_barcode,
         c.case_gdc_id
  FROM   clinical_cases c
  FULL JOIN annotated_cases a
         ON c.case_barcode = a.case_barcode
  WHERE  a.categoryName IS NULL          -- no disqualifying annotation
     AND a.classificationName IS NULL
)

/* 4) join to release-14 file metadata and GCS URLs */
SELECT DISTINCT
       ec.case_barcode,
       gcs.file_gdc_url AS gdc_file_url
FROM   eligible_cases                       ec
JOIN   `isb-cgc.GDC_metadata.rel14_fileData_current`  f
       ON f.associated_entities__case_gdc_id = ec.case_gdc_id
JOIN   `isb-cgc.GDC_metadata.rel14_GDCfileID_to_GCSurl_NEW`  gcs
       ON gcs.file_gdc_id = f.file_gdc_id
ORDER  BY ec.case_barcode;