-- 1)  Patients in Annotations table with disqualifying entries
WITH annotation_filtered AS (
  SELECT DISTINCT
    case_barcode
  FROM `isb-cgc.TCGA_bioclin_v0.Annotations`
  WHERE entity_type = 'Patient'
    AND (
          category = 'History of unacceptable prior treatment related to a prior/other malignancy'
          OR classification = 'Redaction'
        )
),

-- 2)  Female BRCA patients aged ≤ 30 (in years) from the Clinical table
clinical_filtered AS (
  SELECT DISTINCT
    case_barcode,
    case_gdc_id
  FROM `isb-cgc.TCGA_bioclin_v0.Clinical`
  WHERE disease_code = 'BRCA'
    AND UPPER(gender) = 'FEMALE'
    AND age_at_diagnosis IS NOT NULL
    AND (age_at_diagnosis / 365.25) <= 30     -- convert days to years
),

-- 3)  FULL-JOIN logic: keep only patients that are NOT in the annotation-filtered set
eligible_cases AS (
  SELECT
    c.case_barcode,
    c.case_gdc_id
  FROM clinical_filtered c
  LEFT JOIN annotation_filtered a
    ON c.case_barcode = a.case_barcode
  WHERE a.case_barcode IS NULL                -- both categoryName & classificationName are NULL
)

-- 4)  Fetch GDC file URLs (archive release 14) for the remaining cases
SELECT DISTINCT
  e.case_barcode,
  g.file_gdc_url
FROM eligible_cases                AS e
JOIN `isb-cgc.GDC_metadata.rel14_fileData_current`        AS f
  ON f.case_gdc_id = e.case_gdc_id
JOIN `isb-cgc.GDC_metadata.rel14_GDCfileID_to_GCSurl_NEW` AS g
  ON g.file_gdc_id = f.file_gdc_id
ORDER BY
  e.case_barcode;