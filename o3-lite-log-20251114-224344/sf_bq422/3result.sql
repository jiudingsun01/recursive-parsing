WITH data AS (
    /* 1.  NLST CT instances with needed fields */
    SELECT
        "PatientID",
        "SeriesInstanceUID",
        "instance_size"                          AS instance_size_bytes,
        TRY_TO_DOUBLE("SliceThickness")          AS slice_thick,
        "ExposureInmAs"                          AS exposure
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "collection_id" = 'nlst'
      AND "Modality" = 'CT'
),

/* 2.  Series–level sizes (MiB) per patient */
series_sizes AS (
    SELECT
        "PatientID"                             AS patient_id,
        "SeriesInstanceUID"                     AS series_uid,
        SUM(instance_size_bytes)/(1024*1024)    AS series_size_mib
    FROM data
    GROUP BY
        "PatientID",
        "SeriesInstanceUID"
),

/* 3.  Patient–level slice-interval & exposure statistics */
patient_stats AS (
    SELECT
        "PatientID"                                      AS patient_id,
        MAX(slice_thick)  AS max_slice,
        MIN(slice_thick)  AS min_slice,
        MAX(exposure)     AS max_exposure,
        MIN(exposure)     AS min_exposure
    FROM data
    GROUP BY
        "PatientID"
),

/* 4.  Patient-level differences */
patient_diffs AS (
    SELECT
        patient_id,
        (max_slice    - min_slice)   AS slice_diff,
        (max_exposure - min_exposure) AS exposure_diff
    FROM patient_stats
),

/* 5.  Top-3 patients by slice interval tolerance */
slice_top3_patients AS (
    SELECT
        patient_id
    FROM patient_diffs
    WHERE slice_diff IS NOT NULL
    ORDER BY slice_diff DESC
    LIMIT 3
),

/* 6.  Top-3 patients by exposure difference */
exposure_top3_patients AS (
    SELECT
        patient_id
    FROM patient_diffs
    WHERE exposure_diff IS NOT NULL
    ORDER BY exposure_diff DESC
    LIMIT 3
),

/* 7.  Average series size for each group */
avg_size_slice AS (
    SELECT
        'Top 3 by Slice Interval'            AS group_label,
        ROUND(AVG(series_size_mib), 4)       AS avg_series_size_mib
    FROM series_sizes
    WHERE patient_id IN (SELECT patient_id FROM slice_top3_patients)
),
avg_size_exposure AS (
    SELECT
        'Top 3 by Max Exposure'              AS group_label,
        ROUND(AVG(series_size_mib), 4)       AS avg_series_size_mib
    FROM series_sizes
    WHERE patient_id IN (SELECT patient_id FROM exposure_top3_patients)
)

/* 8.  Final result */
SELECT * FROM avg_size_slice
UNION ALL
SELECT * FROM avg_size_exposure;