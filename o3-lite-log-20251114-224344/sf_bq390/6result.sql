WITH t2_studies AS (  /* studies with at least one T2-weighted MR axial series */
    SELECT DISTINCT "StudyInstanceUID"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "collection_id" = 'qin_prostate_repeatability'
      AND "Modality" = 'MR'
      AND LOWER("SeriesDescription") LIKE '%t2%'
      AND (LOWER("SeriesDescription") LIKE '%ax%' OR LOWER("SeriesDescription") LIKE '%axial%')
),
pz_seg_studies AS (   /* studies that contain “Peripheral zone” segmentations */
    SELECT DISTINCT s."StudyInstanceUID"
    FROM IDC.IDC_V17.SEGMENTATIONS     s
    JOIN IDC.IDC_V17.DICOM_ALL         d
          ON d."StudyInstanceUID" = s."StudyInstanceUID"
    WHERE d."collection_id" = 'qin_prostate_repeatability'
      AND LOWER(s."SegmentedPropertyType":"CodeMeaning"::STRING) LIKE '%peripheral%'
      AND LOWER(s."SegmentedPropertyType":"CodeMeaning"::STRING) LIKE '%zone%'
)
SELECT DISTINCT t."StudyInstanceUID"
FROM t2_studies t
JOIN pz_seg_studies p
  ON t."StudyInstanceUID" = p."StudyInstanceUID";