SELECT
    P."PatientID"                                                        AS "Patient_ID",
    TO_NUMBER(REGEXP_SUBSTR(P."PatientAge", '[0-9]+'))                   AS "Patient_Age_Years",
    P."PatientSex"                                                       AS "Patient_Sex",
    P."StudyInstanceUID"                                                 AS "Study_Instance_UID",
    P."SeriesInstanceUID"                                                AS "Series_Instance_UID",
    P."StudyDate"                                                        AS "Study_Date",
    COALESCE(A."series_aws_url", P."gcs_url")                            AS "Storage_URL",
    ROUND(SUM(P."instance_size") / 1000000, 2)                           AS "Series_Size_MB"
FROM  IDC.IDC_V17.DICOM_PIVOT  P
LEFT JOIN IDC.IDC_V17.DICOM_ALL A
       ON P."SeriesInstanceUID" = A."SeriesInstanceUID"
WHERE
      TO_NUMBER(REGEXP_SUBSTR(P."PatientAge", '[0-9]+')) = 18
  AND P."PatientSex" = 'M'
  AND UPPER(P."BodyPartExamined") = 'MEDIASTINUM'
  AND P."StudyDate" > '2014-09-01'
GROUP BY
      P."PatientID",
      TO_NUMBER(REGEXP_SUBSTR(P."PatientAge", '[0-9]+')),
      P."PatientSex",
      P."StudyInstanceUID",
      P."SeriesInstanceUID",
      P."StudyDate",
      COALESCE(A."series_aws_url", P."gcs_url")
ORDER BY
      "Patient_ID",
      "Study_Date";