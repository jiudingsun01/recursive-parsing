SELECT
    "collection_id"                                                 AS "CollectionID",
    "StudyInstanceUID"                                               AS "StudyInstanceUID",
    "SeriesInstanceUID"                                              AS "SeriesInstanceUID",
    ROUND(SUM("instance_size")/1024, 4)                              AS "TotalSize_KB",
    'https://viewer.imaging.datacommons.cancer.gov/viewer/' ||
       "StudyInstanceUID"                                           AS "viewer_url"
FROM
    IDC.IDC_V17.DICOM_ALL
WHERE
        "Modality" IN ('SEG', 'RTSTRUCT')
    AND "SOPClassUID" = '1.2.840.10008.5.1.4.1.1.66.4'
    -- ensure no references to other series, images, or sources
    AND ( ("ReferencedSeriesSequence"          IS NULL OR "ReferencedSeriesSequence"          = '[]')
       AND ("ReferencedImageSequence"          IS NULL OR "ReferencedImageSequence"          = '[]')
       AND ("SourceImageSequence"              IS NULL OR "SourceImageSequence"              = '[]')
       AND ("ReferencedRawDataSequence"        IS NULL OR "ReferencedRawDataSequence"        = '[]')
       AND ("ReferencedImageEvidenceSequence"  IS NULL OR "ReferencedImageEvidenceSequence"  = '[]')
       AND ("ReferencedPatientSequence"        IS NULL OR "ReferencedPatientSequence"        = '[]') )
GROUP BY
    "collection_id",
    "StudyInstanceUID",
    "SeriesInstanceUID"
ORDER BY
    "TotalSize_KB" DESC;