WITH nlst_ct AS (
    /* 1.  NLST CT instances with numeric slice interval and exposure values                                        */
    SELECT  
        "PatientID"                                   AS patient_id,
        "SeriesInstanceUID"                           AS series_uid,
        "instance_size"                               AS instance_size_bytes,
        TRY_TO_DOUBLE(SPLIT_PART("SpacingBetweenSlices", '\\', 1))  AS slice_interval_mm,
        TRY_TO_DOUBLE(SPLIT_PART("Exposure", '\\', 1))              AS exposure_mAs
    FROM   IDC.IDC_V17.DICOM_ALL
    WHERE  "collection_name" = 'NLST'
      AND  "Modality" = 'CT'
),  

/* 2.  Aggregate per patient-series to get series size and representative (unique)     */
/*     slice interval & exposure values (they are normally constant within a series).  */
series_sizes AS (
    SELECT
        patient_id,
        series_uid,
        SUM(instance_size_bytes)                              AS series_size_bytes,
        MAX(slice_interval_mm)                                AS slice_interval_mm,
        MAX(exposure_mAs)                                     AS exposure_mAs
    FROM   nlst_ct
    GROUP  BY patient_id, series_uid
),  

/* 3.  Compute per-patient variation metrics                                           */
patient_variation AS (
    SELECT
        patient_id,
        /* slice interval tolerance per patient */
        MAX(slice_interval_mm) - MIN(slice_interval_mm)       AS slice_interval_diff,
        /* exposure difference per patient */
        MAX(exposure_mAs)  - COALESCE(MIN(exposure_mAs),0)    AS exposure_diff
    FROM   series_sizes
    WHERE  slice_interval_mm IS NOT NULL
        OR exposure_mAs IS NOT NULL
    GROUP  BY patient_id
),  

/* 4.  Top-3 patients by slice interval tolerance                                      */
top_slice_patients AS (
    SELECT  patient_id
    FROM    patient_variation
    WHERE   slice_interval_diff IS NOT NULL
    ORDER BY slice_interval_diff DESC
    LIMIT   3
),  

/* 5.  Top-3 patients by exposure difference                                           */
top_exposure_patients AS (
    SELECT  patient_id
    FROM    patient_variation
    WHERE   exposure_diff IS NOT NULL
    ORDER BY exposure_diff DESC
    LIMIT   3
),  

/* 6.  Average series size (MiB) for the selected patient groups                       */
avg_series_size_slice AS (
    SELECT  AVG(series_size_bytes / 1048576) AS avg_mib
    FROM    series_sizes
    WHERE   patient_id IN (SELECT patient_id FROM top_slice_patients)
),  
avg_series_size_exposure AS (
    SELECT  AVG(series_size_bytes / 1048576) AS avg_mib
    FROM    series_sizes
    WHERE   patient_id IN (SELECT patient_id FROM top_exposure_patients)
)  

/* 7.  Present results                                                                 */
SELECT 'Top 3 by Slice Interval' AS group_label,
       ROUND(avg_mib, 4)          AS average_series_size_mib
FROM   avg_series_size_slice

UNION ALL

SELECT 'Top 3 by Max Exposure'   AS group_label,
       ROUND(avg_mib, 4)          AS average_series_size_mib
FROM   avg_series_size_exposure;