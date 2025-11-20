SELECT 
  "collection_id"                                            AS "Collection_ID",
  "StudyInstanceUID"                                         AS "StudyInstanceUID",
  'https://viewer.imaging.datacommons.cancer.gov/viewer/' ||
    "StudyInstanceUID"                                       AS "Viewer_URL",
  "SeriesInstanceUID"                                        AS "SeriesInstanceUID",
  ROUND(SUM("instance_size") / 1024 , 4)                     AS "Total_Size_KB"
FROM
  IDC.IDC_V17.DICOM_ALL
WHERE
      "Modality" IN ('SEG','RTSTRUCT')
  AND "SOPClassUID" = '1.2.840.10008.5.1.4.1.1.66.4'
  AND ( "ReferencedSeriesSequence" IS NULL 
        OR "ReferencedSeriesSequence" = '[]')
  AND ( "ReferencedImageSequence" IS NULL 
        OR "ReferencedImageSequence" = '[]')
  AND ( "SourceImageSequence" IS NULL 
        OR "SourceImageSequence" = '[]')
GROUP BY
  "collection_id",
  "StudyInstanceUID",
  "SeriesInstanceUID"
ORDER BY
  "Total_Size_KB" DESC;