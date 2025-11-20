SELECT
    "collection_name"                    AS "Collection",
    "StudyInstanceUID"                   AS "StudyInstanceUID",
    "SeriesInstanceUID"                  AS "SeriesInstanceUID",
    ROUND(SUM("instance_size") / 1024, 2) AS "TotalSize_KB",
    'https://viewer.imaging.datacommons.cancer.gov/viewer/' || "StudyInstanceUID" AS "Viewer_URL"
FROM
    IDC.IDC_V17.DICOM_ALL
WHERE
    "Modality" IN ('SEG', 'RTSTRUCT')
    AND "SOPClassUID" = '1.2.840.10008.5.1.4.1.1.66.4'
    -- Exclude instances that reference other series/images/sources
    AND ( ("ReferencedSeriesSequence" IS NULL OR "ReferencedSeriesSequence" = '[]')
          AND ("ReferencedImageSequence"  IS NULL OR "ReferencedImageSequence"  = '[]')
          AND ("SourceImageSequence"      IS NULL OR "SourceImageSequence"      = '[]')
          AND "ReferencedSOPInstanceUID" IS NULL )
GROUP BY
    "collection_name",
    "StudyInstanceUID",
    "SeriesInstanceUID"
ORDER BY
    "TotalSize_KB" DESC;