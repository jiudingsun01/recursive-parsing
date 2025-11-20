WITH filtered_series AS (
    /* Select series that meet the demographic, anatomic and date criteria */
    SELECT DISTINCT
           P."PatientID",
           P."PatientSex",
           P."PatientAge",
           P."StudyInstanceUID",
           P."StudyDate",
           P."SeriesInstanceUID",
           P."BodyPartExamined"
    FROM IDC.IDC_V17.DICOM_PIVOT P
    WHERE P."PatientSex" = 'M'
      AND TRY_TO_NUMBER(REGEXP_SUBSTR(P."PatientAge", '\\d+')) = 18     -- exactly 18 years old
      AND P."BodyPartExamined" = 'MEDIASTINUM'
      AND P."StudyDate" > '2014-09-01'
),
series_sizes AS (
    /* Compute total size (MB) and obtain storage location for every series */
    SELECT
           A."SeriesInstanceUID",
           MAX(A."series_aws_url") AS "series_aws_url",
           ROUND(SUM(A."instance_size") / 1000000, 2) AS "series_size_mb"
    FROM IDC.IDC_V17.DICOM_ALL A
    GROUP BY A."SeriesInstanceUID"
)
SELECT
       F."PatientID",
       F."PatientSex",
       F."PatientAge",
       F."StudyInstanceUID",
       F."StudyDate",
       F."SeriesInstanceUID",
       F."BodyPartExamined",
       S."series_aws_url",
       S."series_size_mb"
FROM filtered_series F
JOIN series_sizes  S
  ON F."SeriesInstanceUID" = S."SeriesInstanceUID"
ORDER BY F."PatientID",
         F."SeriesInstanceUID";