SELECT
  COUNT(DISTINCT "StudyInstanceUID") AS "UNIQUE_STUDY_COUNT"
FROM
  IDC.IDC_V17.DICOM_ALL
WHERE
  "collection_id" = 'qin_prostate_repeatability'
  AND (
        -- Diffusion-weighted imaging series
        "SeriesDescription" ILIKE '%DWI%'
        -- Apparent Diffusion Coefficient series
     OR "SeriesDescription" ILIKE '%APPARENT DIFFUSION COEFFICIENT%'
        -- T2-weighted axial images
     OR ("SeriesDescription" ILIKE '%T2%' AND "SeriesDescription" ILIKE '%WEIGHTED%' AND "SeriesDescription" ILIKE '%AXIAL%')
        -- T2-weighted axial segmentations
     OR ("SeriesDescription" ILIKE '%T2%' AND "SeriesDescription" ILIKE '%AXIAL%' AND "SeriesDescription" ILIKE '%SEGMENT%')
     );