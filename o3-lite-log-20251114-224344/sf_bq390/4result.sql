/*  Distinct studies in the qin_prostate_repeatability collection that
    (1) contain at least one MR series whose description indicates a T2-weighted axial acquisition, and
    (2) have an associated SEG object whose SegmentedPropertyType CodeMeaning is “Peripheral zone”.
*/
WITH t2_studies AS (
    SELECT DISTINCT "StudyInstanceUID"
    FROM IDC.IDC_V17.DICOM_PIVOT
    WHERE "collection_id" = 'qin_prostate_repeatability'
      AND "Modality" = 'MR'
      AND "SeriesDescription" ILIKE '%T2%'                    -- T2-weighted
      AND ( "SeriesDescription" ILIKE '%AX%'                  -- axial
             OR "SeriesDescription" ILIKE '%AXIAL%' )
),
seg_studies AS (
    SELECT DISTINCT "StudyInstanceUID"
    FROM IDC.IDC_V17.SEGMENTATIONS
    WHERE LOWER("SegmentedPropertyType":"CodeMeaning"::STRING) LIKE '%peripheral zone%'
)
SELECT DISTINCT t2."StudyInstanceUID"
FROM t2_studies t2
JOIN seg_studies s
  ON t2."StudyInstanceUID" = s."StudyInstanceUID";