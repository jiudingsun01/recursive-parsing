WITH base AS (
    SELECT
        "PatientID",
        "PatientSex",
        TRY_TO_NUMBER(REGEXP_REPLACE("PatientAge", '[^0-9]', '')) AS patient_age_years,
        "BodyPartExamined",
        "StudyDate",
        "StudyInstanceUID",
        "SeriesInstanceUID",
        "series_aws_url",
        "instance_size"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE
        "PatientSex" = 'M'
        AND TRY_TO_NUMBER(REGEXP_REPLACE("PatientAge", '[^0-9]', '')) = 18    -- exactly 18 years old
        AND "BodyPartExamined" = 'MEDIASTINUM'                               -- required body part
        AND "StudyDate" > '2014-09-01'                                        -- study date strictly after 2014-09-01
)
SELECT
    "PatientID",                               -- identification details
    "PatientSex",
    patient_age_years        AS "PatientAge",
    "BodyPartExamined",
    "StudyDate",
    "StudyInstanceUID",                        -- study information
    "SeriesInstanceUID",                       -- series information
    /* Construct series-level AWS URL */
    CONCAT(
        's3://',
        SPLIT_PART(SPLIT_PART("series_aws_url", '//', 2), '/', 1),
        '/',
        "SeriesInstanceUID",
        '/*'
    ) AS "Series_AWS_URL",                     -- storage location
    ROUND(SUM("instance_size") / 1000000, 2) AS "Series_Size_MB"  -- total size in MB
FROM base
GROUP BY
    "PatientID",
    "PatientSex",
    patient_age_years,
    "BodyPartExamined",
    "StudyDate",
    "StudyInstanceUID",
    "SeriesInstanceUID",
    CONCAT(
        's3://',
        SPLIT_PART(SPLIT_PART("series_aws_url", '//', 2), '/', 1),
        '/',
        "SeriesInstanceUID",
        '/*'
    )
ORDER BY
    "PatientID",
    "StudyDate",
    "SeriesInstanceUID";