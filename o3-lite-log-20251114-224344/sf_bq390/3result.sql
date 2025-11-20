WITH t2_axial_studies AS (
    SELECT DISTINCT "StudyInstanceUID"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "collection_id" = 'qin_prostate_repeatability'
      AND "Modality" = 'MR'
      AND LOWER("SeriesDescription") LIKE '%t2%'
      AND (LOWER("SeriesDescription") LIKE '%axial%' OR LOWER("SeriesDescription") LIKE '%ax%')
),
peripheral_zone_seg_studies AS (
    SELECT DISTINCT "StudyInstanceUID"
    FROM IDC.IDC_V17.SEGMENTATIONS
    WHERE LOWER(TO_VARCHAR("SegmentedPropertyType")) LIKE '%peripheral zone%'
)
SELECT DISTINCT t."StudyInstanceUID"
FROM t2_axial_studies t
JOIN peripheral_zone_seg_studies p
  ON t."StudyInstanceUID" = p."StudyInstanceUID"
ORDER BY t."StudyInstanceUID";