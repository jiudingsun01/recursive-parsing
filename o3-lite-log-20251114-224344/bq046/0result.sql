-- female TCGA-BRCA patients ≤ 30 yrs old, w/o disqualifying annotations,
-- together with all their archive-14 GDC file URLs
WITH
/* 1.  annotations that disqualify a patient                                */
annotation_filtered AS (
  SELECT DISTINCT
         entity_barcode                AS case_barcode,
         category                      AS categoryName,
         classification               AS classificationName
  FROM   `isb-cgc.TCGA_bioclin_v0.Annotations`
  WHERE  entity_type = 'Patient'
         AND (
                category = 'History of unacceptable prior treatment related to a prior/other malignancy'
             OR classification = 'Redaction'
             )
),

/* 2.  clinical BRCA cohort: female, age ≤ 30 yr                            */
clinical_filtered AS (
  SELECT DISTINCT
         case_barcode,
         case_gdc_id
  FROM   `isb-cgc.TCGA_bioclin_v0.Clinical`
  WHERE  disease_code = 'BRCA'
         AND UPPER(gender) = 'FEMALE'
         AND age_at_diagnosis IS NOT NULL
         AND age_at_diagnosis <= 30*365.25            -- ≤ 30 years
),

/* 3.  FULL JOIN, then keep only rows with NO disqualifying annotation      */
eligible_cases AS (                        -- only the wanted BRCA patients
  SELECT
    COALESCE(cf.case_barcode , af.case_barcode) AS case_barcode,
    cf.case_gdc_id                              AS case_gdc_id
  FROM   clinical_filtered  cf
  FULL JOIN annotation_filtered af
         ON cf.case_barcode = af.case_barcode
  WHERE  af.categoryName      IS NULL          -- no bad annotation
     AND af.classificationName IS NULL
     AND cf.case_barcode       IS NOT NULL     -- must belong to BRCA cohort
)

/* 4.  connect the eligible cases to archive-14 file IDs & URLs             */
SELECT DISTINCT
       ec.case_barcode,
       ec.case_gdc_id,
       gcs.file_gdc_url
FROM   eligible_cases                                ec
JOIN   `isb-cgc.GDC_metadata.rel14_fileData_current` fd
       ON fd.associated_entities__case_gdc_id = ec.case_gdc_id
JOIN   `isb-cgc.GDC_metadata.rel14_GDCfileID_to_GCSurl_NEW` gcs
       ON gcs.file_gdc_id = fd.file_gdc_id
ORDER  BY ec.case_barcode, gcs.file_gdc_url;