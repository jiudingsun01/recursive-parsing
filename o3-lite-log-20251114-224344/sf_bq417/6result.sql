/*  Information for imaging series of male patients whose numeric age is 18,
    BodyPartExamined = 'MEDIASTINUM', with StudyDate  > 2014-09-01.
    The query looks for data in both DICOM_ALL and DICOM_PIVOT, aggregates
    size per series, and returns patient, study, series, storage location,
    and total size in MB (rounded to 4 dp).                                          */

WITH instances AS (
         /* ----------  Instances coming from DICOM_ALL  ---------- */
         SELECT
             da."SeriesInstanceUID",
             da."StudyInstanceUID",
             da."StudyDate",
             da."BodyPartExamined",
             da."PatientSex",
             da."PatientAge",
             da."collection_id"   AS "CollectionID",
             da."collection_name" AS "CollectionName",
             da."series_aws_url"  AS "SeriesAWSURL",
             NULL                 AS "GCS_URL",
             dm."PatientID",
             da."instance_size"
         FROM IDC.IDC_V17.DICOM_ALL  da
         LEFT JOIN IDC.IDC_V17.DICOM_METADATA dm
                ON dm."SeriesInstanceUID" = da."SeriesInstanceUID"

         UNION ALL

         /* ----------  Instances coming from DICOM_PIVOT ---------- */
         SELECT
             dp."SeriesInstanceUID",
             dp."StudyInstanceUID",
             dp."StudyDate",
             dp."BodyPartExamined",
             dp."PatientSex",
             dp."PatientAge",
             NULL                  AS "CollectionID",
             NULL                  AS "CollectionName",
             NULL                  AS "SeriesAWSURL",
             dp."gcs_url"          AS "GCS_URL",
             dp."PatientID",
             dp."instance_size"
         FROM IDC.IDC_V17.DICOM_PIVOT dp
)
, per_series AS (
     SELECT
         "SeriesInstanceUID",
         "StudyInstanceUID",
         MAX("StudyDate")         AS "StudyDate",
         MAX("BodyPartExamined")  AS "BodyPartExamined",
         MAX("PatientSex")        AS "PatientSex",
         MAX("PatientAge")        AS "PatientAge",
         MAX("CollectionID")      AS "CollectionID",
         MAX("CollectionName")    AS "CollectionName",
         MAX("SeriesAWSURL")      AS "SeriesAWSURL",
         MAX("GCS_URL")           AS "GCS_URL",
         MAX("PatientID")         AS "PatientID",
         SUM("instance_size")     AS total_bytes
     FROM instances
     GROUP BY
         "SeriesInstanceUID",
         "StudyInstanceUID"
)
SELECT
    "CollectionID",
    "CollectionName",
    "PatientID",
    "PatientAge",
    "PatientSex",
    "StudyInstanceUID",
    "SeriesInstanceUID",
    COALESCE("SeriesAWSURL", "GCS_URL")    AS "StorageLocation",
    ROUND(total_bytes / 1000000.0 , 4)     AS "SeriesSizeMB"
FROM   per_series
WHERE      "PatientSex"       = 'M'
       AND "BodyPartExamined" = 'MEDIASTINUM'
       AND TO_NUMBER( REGEXP_SUBSTR("PatientAge", '\\d+') ) = 18
       AND "StudyDate" > '2014-09-01'
;