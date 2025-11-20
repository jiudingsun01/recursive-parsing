WITH ct_instances AS (
    /*  All CT instances from the NLST collection  */
    SELECT
        "PatientID",
        "SeriesInstanceUID",
        TRY_TO_DOUBLE("SliceThickness")      AS slice_thickness,
        TRY_TO_DOUBLE("Exposure")            AS exposure_value,
        "instance_size"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "collection_id" = 'nlst'
      AND "Modality" = 'CT'
),

/*  Series–level size in MiB  */
series_sizes AS (
    SELECT
        "PatientID",
        "SeriesInstanceUID",
        SUM("instance_size") / 1048576.0  AS series_size_mib   -- bytes ➔ MiB
    FROM ct_instances
    GROUP BY
        "PatientID",
        "SeriesInstanceUID"
),

/*  Patient-level average series size  */
patient_avg_series_size AS (
    SELECT
        "PatientID",
        AVG(series_size_mib) AS avg_series_size_mib
    FROM series_sizes
    GROUP BY
        "PatientID"
),

/*  Patient-level slice–interval difference (= max – min of unique slice thicknesses)  */
patient_slice_diff AS (
    SELECT
        "PatientID",
        MAX(slice_thickness) - MIN(slice_thickness) AS slice_interval_diff
    FROM (
        SELECT DISTINCT
               "PatientID",
               slice_thickness
        FROM ct_instances
        WHERE slice_thickness IS NOT NULL
    ) s
    GROUP BY
        "PatientID"
),

/*  Patient-level exposure difference (= max – min of unique exposure values)  */
patient_exposure_diff AS (
    SELECT
        "PatientID",
        MAX(exposure_value) - MIN(exposure_value) AS exposure_diff
    FROM (
        SELECT DISTINCT
               "PatientID",
               exposure_value
        FROM ct_instances
        WHERE exposure_value IS NOT NULL
    ) e
    GROUP BY
        "PatientID"
),

/*  Top-3 patients by slice-interval difference  */
top3_slice AS (
    SELECT
        "PatientID"
    FROM patient_slice_diff
    ORDER BY slice_interval_diff DESC NULLS LAST
    LIMIT 3
),

/*  Top-3 patients by exposure difference  */
top3_exposure AS (
    SELECT
        "PatientID"
    FROM patient_exposure_diff
    ORDER BY exposure_diff DESC NULLS LAST
    LIMIT 3
),

/*  Average of patient-level average series sizes for each group  */
avg_slice_group AS (
    SELECT
        'Top 3 by Slice Interval'            AS group_label,
        ROUND(AVG(p.avg_series_size_mib),4)  AS average_series_size_mib
    FROM patient_avg_series_size p
    JOIN top3_slice t
      ON p."PatientID" = t."PatientID"
),

avg_exposure_group AS (
    SELECT
        'Top 3 by Max Exposure'              AS group_label,
        ROUND(AVG(p.avg_series_size_mib),4)  AS average_series_size_mib
    FROM patient_avg_series_size p
    JOIN top3_exposure t
      ON p."PatientID" = t."PatientID"
)

/*  Final combined result  */
SELECT * FROM avg_slice_group
UNION ALL
SELECT * FROM avg_exposure_group;