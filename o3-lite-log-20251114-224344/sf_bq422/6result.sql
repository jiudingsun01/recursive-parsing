WITH ct_data AS (   /* NLST CT instances with numeric slice thickness & exposure */
    SELECT
        "PatientID",
        "SeriesInstanceUID",
        "instance_size",
        TRY_TO_DOUBLE("SliceThickness")            AS slice_thickness,
        TRY_TO_DOUBLE("ExposureInmAs")             AS exposure_mas
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "collection_id" = 'nlst'
      AND "Modality" = 'CT'
),
/* series–level size (MiB) */
series_sizes AS (
    SELECT
        "PatientID",
        "SeriesInstanceUID",
        SUM("instance_size") / 1048576.0           AS series_size_mib
    FROM ct_data
    GROUP BY "PatientID", "SeriesInstanceUID"
),
/* patient-level average series size */
patient_avg_series_size AS (
    SELECT
        "PatientID",
        AVG(series_size_mib)                       AS avg_series_size_mib
    FROM series_sizes
    GROUP BY "PatientID"
),
/* patient-level slice-interval tolerance */
patient_slice_diff AS (
    SELECT
        "PatientID",
        MAX(slice_thickness) - MIN(slice_thickness) AS slice_interval_diff
    FROM ct_data
    WHERE slice_thickness IS NOT NULL
    GROUP BY "PatientID"
),
/* patient-level exposure tolerance */
patient_exposure_diff AS (
    SELECT
        "PatientID",
        MAX(exposure_mas) - MIN(exposure_mas)      AS exposure_diff
    FROM ct_data
    WHERE exposure_mas IS NOT NULL
    GROUP BY "PatientID"
),
/* top 3 patients by slice interval difference */
top_slice_patients AS (
    SELECT
        s."PatientID",
        s.slice_interval_diff,
        a.avg_series_size_mib
    FROM patient_slice_diff s
    JOIN patient_avg_series_size a
      ON s."PatientID" = a."PatientID"
    ORDER BY s.slice_interval_diff DESC
    LIMIT 3
),
/* top 3 patients by exposure difference */
top_exposure_patients AS (
    SELECT
        e."PatientID",
        e.exposure_diff,
        a.avg_series_size_mib
    FROM patient_exposure_diff e
    JOIN patient_avg_series_size a
      ON e."PatientID" = a."PatientID"
    ORDER BY e.exposure_diff DESC
    LIMIT 3
)
/* assemble final result */
SELECT
    'Top 3 by Slice Interval'      AS "Group",
    ROUND(AVG(avg_series_size_mib), 4) AS "Average_Series_Size_MiB"
FROM top_slice_patients

UNION ALL

SELECT
    'Top 3 by Max Exposure'        AS "Group",
    ROUND(AVG(avg_series_size_mib), 4) AS "Average_Series_Size_MiB"
FROM top_exposure_patients;