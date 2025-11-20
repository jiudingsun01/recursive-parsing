WITH selected_studies AS (
    SELECT DISTINCT "StudyInstanceUID"
    FROM IDC.IDC_V17.DICOM_PIVOT
    WHERE "collection_id" = 'qin_prostate_repeatability'
      AND (
            UPPER("SeriesDescription") LIKE '%DWI%'
         OR UPPER("SeriesDescription") LIKE '%APPARENT DIFFUSION COEFFICIENT%'
         OR UPPER("SeriesDescription") LIKE '%T2 WEIGHTED AXIAL%'
         OR ( "Modality" = 'SEG' AND UPPER("SeriesDescription") LIKE '%T2 WEIGHTED AXIAL%' )
      )
)
SELECT COUNT(DISTINCT "StudyInstanceUID") AS UNIQUE_STUDY_COUNT
FROM selected_studies;