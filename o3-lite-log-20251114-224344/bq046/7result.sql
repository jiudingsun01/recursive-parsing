/* 1)  Get female BRCA patients ≤ 30 years old                                */
/* 2)  Exclude any patient who has an annotation that is either               */
/*     “History of unacceptable prior treatment related to a prior/other      */
/*      malignancy”  OR  has a classification of “Redaction”.                */
/* 3)  Return every GDC file-URL (release 14) that is associated with the     */
/*     remaining (“eligible”) patients.                                       */
WITH clinical_filtered AS (          -- step-1
  SELECT DISTINCT
         case_gdc_id,
         case_barcode
  FROM   `isb-cgc.TCGA_bioclin_v0.Clinical`
  WHERE  disease_code                = 'BRCA'
    AND  gender                      = 'FEMALE'
    AND  age_at_diagnosis IS NOT NULL
    AND  age_at_diagnosis            <= 30*365              -- ≤30 years
),
annotations_filtered AS (            -- step-2 (patients to throw away)
  SELECT DISTINCT
         case_gdc_id,
         case_barcode,
         category      AS categoryName,
         classification AS classificationName
  FROM   `isb-cgc.TCGA_bioclin_v0.Annotations`
  WHERE  entity_type = 'Patient'
    AND ( category      = 'History of unacceptable prior treatment related to a prior/other malignancy'
       OR classification = 'Redaction')
),
eligible_cases AS (                  -- keep only clinical rows w/o bad annotation
  SELECT c.case_gdc_id,
         c.case_barcode
  FROM   clinical_filtered      AS c
  LEFT JOIN annotations_filtered AS a
         ON (c.case_gdc_id IS NOT NULL AND c.case_gdc_id = a.case_gdc_id)
         OR (c.case_gdc_id IS NULL AND c.case_barcode = a.case_barcode)
  WHERE  a.categoryName      IS NULL
     AND a.classificationName IS NULL
)

SELECT
       ec.case_barcode,
       gcs.file_gdc_url   AS gdc_file_url
FROM   eligible_cases                          AS ec
JOIN   `isb-cgc.GDC_metadata.rel14_fileData_current`      AS fd
       ON fd.case_gdc_id = ec.case_gdc_id
JOIN   `isb-cgc.GDC_metadata.rel14_GDCfileID_to_GCSurl_NEW` AS gcs
       ON gcs.file_gdc_id = fd.file_gdc_id
ORDER BY ec.case_barcode, gcs.file_gdc_url;