WITH unified AS (
    /* Data coming from DICOM_PIVOT (GCS storage) */
    SELECT
        "PatientID",
        "PatientSex",
        "PatientAge",
        "BodyPartExamined",
        "StudyDate",
        "StudyInstanceUID",
        "SeriesInstanceUID",
        "gcs_url"      AS "storage_url",
        "instance_size"
    FROM IDC.IDC_V17.DICOM_PIVOT

    UNION ALL

    /* Data coming from DICOM_ALL (AWS storage) */
    SELECT
        NULL            AS "PatientID",              -- not available in DICOM_ALL
        "PatientSex",
        "PatientAge",
        "BodyPartExamined",
        "StudyDate",
        "StudyInstanceUID",
        "SeriesInstanceUID",
        "series_aws_url" AS "storage_url",
        "instance_size"
    FROM IDC.IDC_V17.DICOM_ALL
)

SELECT
    "PatientID",                          -- identification detail
    "PatientSex",
    "PatientAge",
    "StudyInstanceUID",                   -- study information
    "SeriesInstanceUID",                  -- series information
    MIN("StudyDate")      AS "StudyDate",
    "BodyPartExamined",
    MIN("storage_url")    AS "storage_location",     -- storage location (GCS or AWS)
    ROUND(SUM("instance_size") / 1000000, 2) AS "series_size_mb"  -- total size in MB
FROM unified
WHERE
    "BodyPartExamined" = 'MEDIASTINUM'
    AND "PatientSex" = 'M'
    AND TRY_TO_NUMBER(REGEXP_SUBSTR("PatientAge", '[0-9]{1,3}')) = 18   -- exactly 18 years old
    AND "StudyDate" > '2014-09-01'                                      -- strictly after 1-Sep-2014
GROUP BY
    "PatientID",
    "PatientSex",
    "PatientAge",
    "StudyInstanceUID",
    "SeriesInstanceUID",
    "BodyPartExamined"
ORDER BY
    "series_size_mb" DESC;