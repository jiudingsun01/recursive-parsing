WITH
-- 1) Studies in the requested collection that have T2-weighted axial MR series
t2_mr_studies AS (
    SELECT DISTINCT "StudyInstanceUID"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "collection_id" = 'qin_prostate_repeatability'
      AND "Modality" = 'MR'
      AND "SeriesDescription" ILIKE '%T2%'
      AND (
            "SeriesDescription" ILIKE '%AX%'             -- axial hinted in series description
         OR "ImageType"::STRING ILIKE '%AX%'             -- axial hinted in image type
         OR "ImageType"::STRING ILIKE '%AXIAL%'          -- alternative axial wording
      )
),
-- 2) Studies in the same collection that have segmentations whose SegmentedPropertyType is “Peripheral zone”
pz_seg_studies AS (
    SELECT DISTINCT d."StudyInstanceUID"
    FROM IDC.IDC_V17.SEGMENTATIONS                AS s
    JOIN IDC.IDC_V17.DICOM_ALL                    AS d
          ON d."SOPInstanceUID" = s."SOPInstanceUID"
    WHERE d."collection_id" = 'qin_prostate_repeatability'
      AND LOWER(s."SegmentedPropertyType":"CodeMeaning"::STRING) LIKE '%peripheral zone%'
)
-- 3) Intersection of the two criteria
SELECT DISTINCT t2."StudyInstanceUID"
FROM t2_mr_studies AS t2
JOIN pz_seg_studies AS pz
  ON t2."StudyInstanceUID" = pz."StudyInstanceUID"
ORDER BY t2."StudyInstanceUID";