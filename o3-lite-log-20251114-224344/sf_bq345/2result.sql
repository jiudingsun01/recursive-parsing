SELECT
    "collection_name"                                        AS "CollectionName",
    "StudyInstanceUID",
    "SeriesInstanceUID",
    ROUND(SUM("instance_size")/1024, 4)                     AS "Size_KB",
    CONCAT('https://viewer.imaging.datacommons.cancer.gov/viewer/', "StudyInstanceUID") 
                                                            AS "viewer_url"
FROM
    IDC.IDC_V17.DICOM_ALL
WHERE
        "Modality" IN ('SEG', 'RTSTRUCT')
    AND "SOPClassUID" = '1.2.840.10008.5.1.4.1.1.66.4'
    AND ("ReferencedSeriesSequence" IS NULL OR "ReferencedSeriesSequence" = '[]')
    AND ("ReferencedImageSequence"  IS NULL OR "ReferencedImageSequence"  = '[]')
    AND ("SourceImageSequence"      IS NULL OR "SourceImageSequence"      = '[]')
    AND "instance_size" IS NOT NULL
GROUP BY
    "collection_name",
    "StudyInstanceUID",
    "SeriesInstanceUID"
ORDER BY
    "Size_KB" DESC;