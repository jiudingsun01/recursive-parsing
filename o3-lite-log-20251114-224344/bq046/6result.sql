-- Find BRCA female cases diagnosed at age ≤ 30 yrs that have
-- NO problematic annotations, then return their GDC file URLs
-- (archive release 14)

WITH
/* 1.  Clinical cases that satisfy BRCA / FEMALE / age ≤ 30 yrs */
clinical_filtered AS (
  SELECT
    DISTINCT
    case_barcode,
    case_gdc_id
  FROM
    `isb-cgc.TCGA_bioclin_v0.Clinical`
  WHERE
    disease_code = 'BRCA'
    AND gender = 'FEMALE'
    -- age_at_diagnosis is stored in days; 30 years ≈ 30*365 days
    AND age_at_diagnosis IS NOT NULL
    AND age_at_diagnosis <= 30*365
),

/* 2.  Patients that have disqualifying annotations                 */
annotations_filtered AS (
  SELECT
    DISTINCT
    case_barcode,
    category  AS categoryName,
    classification AS classificationName
  FROM
    `isb-cgc.TCGA_bioclin_v0.Annotations`
  WHERE
    entity_type = 'Patient'
    AND ( category = 'History of unacceptable prior treatment related to a prior/other malignancy'
          OR classification = 'Redaction' )
),

/* 3.  FULL JOIN the two sets; keep only rows that have *no* bad annotations */
joined AS (
  SELECT
    c.case_barcode,
    c.case_gdc_id,
    a.categoryName,
    a.classificationName
  FROM
    clinical_filtered AS c
    FULL JOIN annotations_filtered AS a
      ON c.case_barcode = a.case_barcode
),

eligible_cases AS (
  SELECT
    case_barcode,
    case_gdc_id
  FROM
    joined
  WHERE
    categoryName     IS NULL   -- no disqualifying category
    AND classificationName IS NULL   -- no disqualifying classification
),

/* 4.  All files (archive release 14, current) that belong to those cases */
case_files AS (
  SELECT DISTINCT
    ec.case_barcode,
    f.file_gdc_id
  FROM
    eligible_cases            AS ec
    JOIN `isb-cgc.GDC_metadata.rel14_fileData_current` AS f
      ON f.case_gdc_id = ec.case_gdc_id
),

/* 5.  Map file IDs to their GDC URLs (release-14 URL table) */
files_with_urls AS (
  SELECT
    cf.case_barcode,
    u.file_gdc_url
  FROM
    case_files AS cf
    JOIN `isb-cgc.GDC_metadata.rel14_GDCfileID_to_GCSurl_NEW` AS u
      ON u.file_gdc_id = cf.file_gdc_id
)

-- 6.  Final result
SELECT DISTINCT
  case_barcode,
  file_gdc_url
FROM
  files_with_urls
ORDER BY
  case_barcode;