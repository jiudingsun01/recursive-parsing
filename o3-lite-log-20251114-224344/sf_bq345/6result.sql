SELECT
    "collection_name"                           AS "Collection",
    "StudyInstanceUID"                          AS "StudyInstanceUID",
    "SeriesInstanceUID"                         AS "SeriesInstanceUID",
    CONCAT('https://viewer.imaging.datacommons.cancer.gov/viewer/', "StudyInstanceUID") 
                                               AS "Viewer_URL",
    ROUND(SUM("instance_size")/1024, 4)         AS "TotalSize_KB"
FROM
    IDC.IDC_V17.DICOM_ALL
WHERE
        "Modality" IN ('SEG', 'RTSTRUCT')
    AND "SOPClassUID" = '1.2.840.10008.5.1.4.1.1.66.4'
    AND ( "ReferencedSeriesSequence" IS NULL OR "ReferencedSeriesSequence"::string IN ('', '[]') )
    AND ( "ReferencedImageSequence"  IS NULL OR "ReferencedImageSequence"::string  IN ('', '[]') )
    AND ( "SourceImageSequence"      IS NULL OR "SourceImageSequence"::string      IN ('', '[]') )
GROUP BY
    "collection_name",
    "StudyInstanceUID",
    "SeriesInstanceUID"
ORDER BY
    "TotalSize_KB" DESC;