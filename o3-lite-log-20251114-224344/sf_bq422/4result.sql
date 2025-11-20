WITH ct_nlst AS (   -- NLST CT instances with numeric slice interval & exposure
    SELECT
        "PatientID",
        "SeriesInstanceUID",
        TRY_TO_DOUBLE("SpacingBetweenSlices")  AS slice_interval,
        TRY_TO_DOUBLE("Exposure")              AS exposure,
        "instance_size"                        AS inst_size_bytes
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "collection_id" = 'nlst'
      AND "Modality" = 'CT'
      AND "PatientID" IS NOT NULL
      AND "SeriesInstanceUID" IS NOT NULL
),
-- --------------------------------------------------
-- Series–level size (MiB)
series_sizes AS (
    SELECT
        "PatientID",
        "SeriesInstanceUID",
        SUM(inst_size_bytes) / 1048576.0 AS series_size_mib
    FROM ct_nlst
    GROUP BY
        "PatientID",
        "SeriesInstanceUID"
),
-- --------------------------------------------------
-- Patient-level slice-interval & exposure variations
patient_variations AS (
    SELECT
        "PatientID",
        MAX(slice_interval) - MIN(slice_interval)     AS slice_diff,
        MAX(exposure)      - MIN(exposure)            AS exposure_diff
    FROM (
        SELECT DISTINCT
            "PatientID",
            slice_interval,
            exposure
        FROM ct_nlst
    )
    GROUP BY
        "PatientID"
),
-- --------------------------------------------------
-- Top 3 patients by slice-interval tolerance
top_slice_patients AS (
    SELECT "PatientID"
    FROM   patient_variations
    WHERE  slice_diff IS NOT NULL
    ORDER BY slice_diff DESC
    LIMIT 3
),
-- --------------------------------------------------
-- Top 3 patients by exposure difference
top_exposure_patients AS (
    SELECT "PatientID"
    FROM   patient_variations
    WHERE  exposure_diff IS NOT NULL
    ORDER BY exposure_diff DESC
    LIMIT 3
),
-- --------------------------------------------------
-- Average series size for each group of patients
avg_sizes AS (
    SELECT
        'Top 3 by Slice Interval' AS group_label,
        AVG(series_size_mib)      AS avg_series_size_mib
    FROM series_sizes
    WHERE "PatientID" IN (SELECT "PatientID" FROM top_slice_patients)
    UNION ALL
    SELECT
        'Top 3 by Max Exposure'   AS group_label,
        AVG(series_size_mib)      AS avg_series_size_mib
    FROM series_sizes
    WHERE "PatientID" IN (SELECT "PatientID" FROM top_exposure_patients)
)
SELECT
    group_label               AS "Group",
    ROUND(avg_series_size_mib, 4) AS "Average_Series_Size_MiB"
FROM avg_sizes;