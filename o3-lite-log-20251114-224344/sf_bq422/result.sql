WITH ct_nlst AS (   --  All CT instances from the NLST collection
SELECT
    "PatientID",
    "SeriesInstanceUID",
    -- instance size is stored in bytes; convert to MiB later
    "instance_size"                                              AS inst_size_bytes,
    TRY_TO_NUMBER("SpacingBetweenSlices")                        AS slice_interval,
    TRY_TO_NUMBER("Exposure")                                    AS exposure
FROM
    IDC.IDC_V17.DICOM_ALL
WHERE
    "collection_id" = 'nlst'
    AND "Modality" = 'CT'
),
-- Aggregate to the series level ----------------------------------------------
series_metrics AS (
SELECT
    "PatientID",
    "SeriesInstanceUID",
    SUM(inst_size_bytes) / POWER(1024,2)                         AS series_size_mib,   -- bytes ➔ MiB
    MAX(slice_interval)                                          AS series_slice_interval,
    MAX(exposure)                                                AS series_exposure
FROM
    ct_nlst
GROUP BY
    "PatientID",
    "SeriesInstanceUID"
),
-- Slice-interval tolerance per patient ----------------------------------------
patient_slice_diff AS (
SELECT
    "PatientID",
    MAX(series_slice_interval) - MIN(series_slice_interval)      AS slice_interval_diff
FROM
    series_metrics
WHERE
    series_slice_interval IS NOT NULL
GROUP BY
    "PatientID"
),
top3_slice_patients AS (        -- top 3 patients by slice interval tolerance
SELECT
    "PatientID"
FROM
    patient_slice_diff
ORDER BY
    slice_interval_diff DESC
LIMIT 3
),
-- Exposure tolerance per patient ---------------------------------------------
patient_exposure_diff AS (
SELECT
    "PatientID",
    MAX(series_exposure) - MIN(series_exposure)                  AS exposure_diff
FROM
    series_metrics
WHERE
    series_exposure IS NOT NULL
GROUP BY
    "PatientID"
),
top3_exposure_patients AS (     -- top 3 patients by exposure tolerance
SELECT
    "PatientID"
FROM
    patient_exposure_diff
ORDER BY
    exposure_diff DESC
LIMIT 3
),
-- Average series size (MiB) for the two groups --------------------------------
avg_size_slice AS (
SELECT
    AVG(series_size_mib) AS avg_series_size_mib
FROM
    series_metrics
WHERE
    "PatientID" IN (SELECT "PatientID" FROM top3_slice_patients)
),
avg_size_exposure AS (
SELECT
    AVG(series_size_mib) AS avg_series_size_mib
FROM
    series_metrics
WHERE
    "PatientID" IN (SELECT "PatientID" FROM top3_exposure_patients)
)
-- Final report ----------------------------------------------------------------
SELECT
    'Top 3 by Slice Interval'         AS group_label,
    ROUND(avg_series_size_mib, 4)     AS avg_series_size_mib
FROM
    avg_size_slice

UNION ALL

SELECT
    'Top 3 by Max Exposure'           AS group_label,
    ROUND(avg_series_size_mib, 4)     AS avg_series_size_mib
FROM
    avg_size_exposure;