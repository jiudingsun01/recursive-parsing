WITH t2_studies AS (
    SELECT DISTINCT "StudyInstanceUID"
    FROM IDC.IDC_V17.DICOM_PIVOT
    WHERE "collection_id" = 'qin_prostate_repeatability'
      AND "Modality" = 'MR'
      AND UPPER("SeriesDescription") LIKE '%T2%'
      AND (UPPER("SeriesDescription") LIKE '%AX%' OR UPPER("SeriesDescription") LIKE '%AXIAL%')
)
SELECT DISTINCT p."StudyInstanceUID"
FROM IDC.IDC_V17.SEGMENTATIONS          AS seg
JOIN IDC.IDC_V17.DICOM_PIVOT            AS p
  ON seg."SeriesInstanceUID" = p."SeriesInstanceUID"
WHERE p."collection_id" = 'qin_prostate_repeatability'
  AND seg."SegmentedPropertyType"::STRING ILIKE '%Peripheral zone%'
  AND p."StudyInstanceUID" IN (SELECT "StudyInstanceUID" FROM t2_studies);