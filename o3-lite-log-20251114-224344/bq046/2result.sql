-- 1)  Patients that have “bad history” annotations
WITH annotation_patients AS (
  SELECT DISTINCT
         case_barcode,
         category        AS categoryName,
         classification  AS classificationName
  FROM  `isb-cgc.TCGA_bioclin_v0.Annotations`
  WHERE entity_type = 'Patient'
    AND ( category = 'History of unacceptable prior treatment related to a prior/other malignancy'
       OR classification = 'Redaction')
),

-- 2)  Female BRCA patients aged ≤ 30 yr (age_at_diagnosis is stored in days)
clinical_patients AS (
  SELECT DISTINCT
         case_barcode,
         case_gdc_id
  FROM  `isb-cgc.TCGA_bioclin_v0.Clinical`
  WHERE disease_code        = 'BRCA'
    AND UPPER(gender)       = 'FEMALE'
    AND age_at_diagnosis IS NOT NULL
    AND age_at_diagnosis/365.25 <= 30              -- 30 years or younger
),

-- 3)  Combine sets keeping ONLY those patients that have NO “bad-history” annotation
filtered_cases AS (
  SELECT cp.case_barcode,
         cp.case_gdc_id
  FROM   clinical_patients  cp
  FULL JOIN annotation_patients ap
         ON cp.case_barcode = ap.case_barcode
  WHERE  ap.categoryName       IS NULL            -- no forbidden category
    AND  ap.classificationName IS NULL            -- no redaction
    AND  cp.case_barcode       IS NOT NULL        -- keep clinical (BRCA) cases only
)

-- 4)  Get the GDC file URLs (archive release-14) that belong to those cases
SELECT DISTINCT
       fc.case_barcode                 AS case_barcode,
       fc.case_gdc_id                  AS case_gdc_id,
       gcs.file_gdc_url                AS gdc_file_url
FROM   filtered_cases                                  fc
JOIN   `isb-cgc.GDC_metadata.rel14_fileData_current`   fd
       ON fd.case_gdc_id = fc.case_gdc_id
JOIN   `isb-cgc.GDC_metadata.rel14_GDCfileID_to_GCSurl_NEW` gcs
       ON gcs.file_gdc_id = fd.file_gdc_id
ORDER BY
       case_barcode,
       gdc_file_url;