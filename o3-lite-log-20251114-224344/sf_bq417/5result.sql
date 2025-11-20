/* 18-year-old male patients (exact age) with MEDIASTINUM studies after 2014-09-01.
   Returns identification, study/series info, AWS location and total series size (MB). */

WITH series_sizes AS (   /* total size (bytes) + one AWS URL per series */
    SELECT
        "SeriesInstanceUID",
        MAX("series_aws_url")        AS "series_aws_url",
        SUM("instance_size")         AS total_bytes
    FROM IDC.IDC_V17.DICOM_ALL
    GROUP BY "SeriesInstanceUID"
)

SELECT
    p."PatientID",
    p."StudyInstanceUID",
    p."SeriesInstanceUID",
    p."StudyDate",
    p."BodyPartExamined",
    s."series_aws_url"                      AS "SeriesAWSUrl",
    ROUND(s.total_bytes / 1000000, 2)       AS "SeriesSizeMB"
FROM IDC.IDC_V17.DICOM_PIVOT  p
JOIN series_sizes               s ON p."SeriesInstanceUID" = s."SeriesInstanceUID"
WHERE p."PatientSex" = 'M'
  AND TO_NUMBER(REGEXP_SUBSTR(p."PatientAge", '[0-9]+')) = 18        -- exactly 18 years
  AND UPPER(p."BodyPartExamined") = 'MEDIASTINUM'
  AND p."StudyDate" > '2014-09-01'
GROUP BY
    p."PatientID",
    p."StudyInstanceUID",
    p."SeriesInstanceUID",
    p."StudyDate",
    p."BodyPartExamined",
    s."series_aws_url",
    s.total_bytes
ORDER BY
    p."PatientID",
    p."SeriesInstanceUID";