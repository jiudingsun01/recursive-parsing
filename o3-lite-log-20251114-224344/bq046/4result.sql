-- Find female TCGA‐BRCA cases diagnosed at ≤ 30 years of age
-- that do NOT appear in redaction / disallowed-treatment annotations,
-- and return all their release-14 GDC file URLs.

WITH annotated_cases AS (        -- 1. cases to EXCLUDE
  SELECT DISTINCT
         a.case_barcode,
         a.category   AS categoryName,
         a.classification AS classificationName
  FROM `isb-cgc.TCGA_bioclin_v0.Annotations` AS a
  WHERE a.entity_type = 'Patient'
    AND ( a.category = 'History of unacceptable prior treatment related to a prior/other malignancy'
          OR a.classification = 'Redaction' )
),

clinical_cases AS (              -- 2. BRCA, female, ≤30 yrs
  SELECT DISTINCT
         c.case_barcode,
         c.case_gdc_id
  FROM `isb-cgc.TCGA_bioclin_v0.Clinical` AS c
  WHERE c.disease_code = 'BRCA'
    AND UPPER(c.gender) = 'FEMALE'
    AND c.age_at_diagnosis IS NOT NULL
    AND c.age_at_diagnosis <= 30*365.25            -- age ≤ 30 years (days)
),

-- 3. FULL JOIN and keep only those without unwanted annotations
eligible_cases AS (
  SELECT
    COALESCE(clin.case_barcode, ann.case_barcode)  AS case_barcode,
    clin.case_gdc_id,
    ann.categoryName,
    ann.classificationName
  FROM clinical_cases AS clin
  FULL JOIN annotated_cases AS ann
          ON clin.case_barcode = ann.case_barcode
  WHERE ann.categoryName IS NULL
    AND ann.classificationName IS NULL             -- exclude annotated cases
)

-- 4. Map to release-14 file IDs and URLs
SELECT DISTINCT
       ec.case_barcode,
       gcs.file_gdc_url
FROM eligible_cases              AS ec
JOIN `isb-cgc.GDC_metadata.rel14_fileData_current`  AS fd
     ON fd.case_gdc_id = ec.case_gdc_id
JOIN `isb-cgc.GDC_metadata.rel14_GDCfileID_to_GCSurl_NEW` AS gcs
     ON gcs.file_gdc_id = fd.file_gdc_id
WHERE fd.file_state = 'released'
  AND gcs.file_gdc_url IS NOT NULL
ORDER BY ec.case_barcode;