WITH combined_meta AS (
    /* Gather patient/study metadata from both tables that carry it */
    SELECT
        "PatientID",
        "PatientSex",
        "PatientAge",
        "BodyPartExamined",
        "StudyDate",
        "StudyInstanceUID",
        "SeriesInstanceUID"
    FROM IDC.IDC_V17.DICOM_METADATA

    UNION ALL

    SELECT
        "PatientID",
        "PatientSex",
        "PatientAge",
        "BodyPartExamined",
        "StudyDate",
        "StudyInstanceUID",
        "SeriesInstanceUID"
    FROM IDC.IDC_V17.DICOM_PIVOT
),
eligible_studies AS (
    /* Keep only those records that satisfy the requested clinical criteria */
    SELECT DISTINCT
        "PatientID",
        "StudyInstanceUID"
    FROM combined_meta
    WHERE UPPER(TRIM("PatientSex")) = 'M'
      AND TRY_TO_NUMBER(REGEXP_SUBSTR("PatientAge", '\\d+')) = 18
      AND UPPER(TRIM("BodyPartExamined")) LIKE 'MEDIASTINUM%'
      AND "StudyDate" > TO_DATE('2014-09-01')
)
SELECT
    es."PatientID",
    a."collection_id"   AS "CollectionID",
    a."collection_name" AS "CollectionName",
    a."StudyInstanceUID",
    a."SeriesInstanceUID",
    a."series_aws_url"  AS "SeriesAWSURL",
    ROUND(SUM(a."instance_size") / 1000000, 2) AS "SeriesSizeMB"
FROM eligible_studies                es
JOIN IDC.IDC_V17.DICOM_ALL a
  ON a."StudyInstanceUID" = es."StudyInstanceUID"
GROUP BY
    es."PatientID",
    a."collection_id",
    a."collection_name",
    a."StudyInstanceUID",
    a."SeriesInstanceUID",
    a."series_aws_url"
ORDER BY
    es."PatientID",
    a."StudyInstanceUID",
    a."SeriesInstanceUID";