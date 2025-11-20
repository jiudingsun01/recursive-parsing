SELECT DISTINCT
       d."StudyInstanceUID"
FROM   IDC.IDC_V17.DICOM_PIVOT        AS d
JOIN   IDC.IDC_V17.SEGMENTATIONS      AS s
       ON d."StudyInstanceUID" = s."StudyInstanceUID"
WHERE  LOWER(d."collection_id") = 'qin_prostate_repeatability'
  AND  d."Modality" = 'MR'
  -- T2-weighted axial MR series
  AND  LOWER(d."SeriesDescription") LIKE '%t2%'
  AND  LOWER(d."SeriesDescription") LIKE '%ax%'
  -- Segmentation labeled “Peripheral zone”
  AND  LOWER(s."SegmentedPropertyType":"CodeMeaning"::string) LIKE '%peripheral zone%'
;