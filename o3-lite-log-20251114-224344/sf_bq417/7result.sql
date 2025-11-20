/*  Find mediastinum series from 18-year-old male patients (study date > 2014-09-01)
    and report identification data together with total series size (MB)            */

WITH metadata AS (          -- patient / study / series attributes
    SELECT
        "SeriesInstanceUID",
        "StudyInstanceUID",
        "PatientID",
        "PatientSex",
        "PatientAge",
        "StudyDate",
        "BodyPartExamined"
    FROM IDC.IDC_V17.DICOM_PIVOT
    WHERE UPPER("BodyPartExamined") = 'MEDIASTINUM'               -- body part filter
      AND UPPER("PatientSex") = 'M'                               -- male only
      AND TO_NUMBER(REGEXP_SUBSTR("PatientAge", '[0-9]+')) = 18   -- exactly 18-year-old
      AND "StudyDate" > '2014-09-01'                              -- date filter
),
sizes AS (              -- aggregate instance sizes and pick one AWS series URL
    SELECT
        "SeriesInstanceUID",
        SUM("instance_size")          AS total_bytes,
        MAX("series_aws_url")         AS "series_aws_url"
    FROM IDC.IDC_V17.DICOM_ALL
    GROUP BY "SeriesInstanceUID"
)
SELECT
    m."PatientID",
    m."PatientSex",
    m."PatientAge",
    m."StudyInstanceUID",
    m."StudyDate",
    m."SeriesInstanceUID",
    s."series_aws_url",
    ROUND(s.total_bytes / 1000000.0, 4) AS "SeriesSizeMB"
FROM metadata m
JOIN sizes    s ON s."SeriesInstanceUID" = m."SeriesInstanceUID"
ORDER BY
    m."PatientID",
    m."StudyDate",
    m."SeriesInstanceUID";