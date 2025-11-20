-- 1)  Get TCGA-BRCA female cases diagnosed at ≤ 30 years old
WITH clinical_brca_female_under30 AS (
  SELECT DISTINCT
         case_barcode ,
         case_gdc_id
  FROM   `isb-cgc.TCGA_bioclin_v0.Clinical`
  WHERE  disease_code        = 'BRCA'
    AND  UPPER(gender)       = 'FEMALE'
    AND  age_at_diagnosis   IS NOT NULL
    AND  age_at_diagnosis    <= 30*365          -- 30 years in days
),

-- 2)  Patients that have “bad” annotations and therefore must be excluded
annotations_filtered AS (
  SELECT DISTINCT
         COALESCE(case_barcode , entity_barcode) AS case_barcode
  FROM   `isb-cgc.TCGA_bioclin_v0.Annotations`
  WHERE  entity_type = 'Patient'
    AND ( category      = 'History of unacceptable prior treatment related to a prior/other malignancy'
       OR classification = 'Redaction' )
),

-- 3)  Keep only the clinical cases that do NOT appear in the bad-annotation list
eligible_cases AS (
  SELECT  c.case_barcode ,
          c.case_gdc_id
  FROM    clinical_brca_female_under30 c
  LEFT JOIN annotations_filtered a
         ON c.case_barcode = a.case_barcode
  WHERE   a.case_barcode IS NULL          -- both categoryName & classificationName are NULL
)

-- 4)  Retrieve all GDC file URLs (archive release 14) for those cases
SELECT DISTINCT
       e.case_barcode                  AS case_barcode ,
       g.file_gdc_url                  AS gdc_file_url
FROM   eligible_cases                               e
JOIN   `isb-cgc.GDC_metadata.rel14_fileData_current` f
       ON f.case_gdc_id = e.case_gdc_id
JOIN   `isb-cgc.GDC_metadata.rel14_GDCfileID_to_GCSurl_NEW` g
       ON g.file_gdc_id = f.file_gdc_id
ORDER BY e.case_barcode ;