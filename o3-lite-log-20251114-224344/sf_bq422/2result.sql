WITH ct_nlst AS (   -- NLST CT instances with needed fields
    SELECT
        "PatientID"            AS patient_id,
        "SeriesInstanceUID"    AS series_uid,
        "instance_size"        AS instance_size_bytes,             -- bytes
        TRY_TO_NUMBER("SpacingBetweenSlices") AS slice_interval_mm, -- may be NULL
        "ExposureInmAs"        AS exposure_mAs                      -- may be NULL
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "collection_id" = 'nlst'
      AND "Modality"      = 'CT'
),

/* ------------------------------------------------------------------
   Patient-level variability metrics
-------------------------------------------------------------------*/
patient_slice_diff AS (
    SELECT
        patient_id,
        MAX(slice_interval_mm) - MIN(slice_interval_mm) AS slice_interval_diff
    FROM ct_nlst
    WHERE slice_interval_mm IS NOT NULL
    GROUP BY patient_id
),
patient_exposure_diff AS (
    SELECT
        patient_id,
        MAX(exposure_mAs) - MIN(exposure_mAs) AS exposure_diff
    FROM ct_nlst
    WHERE exposure_mAs IS NOT NULL
    GROUP BY patient_id
),

/* ------------------------------------------------------------------
   Top-3 patients by each metric
-------------------------------------------------------------------*/
slice_top3_patients AS (
    SELECT patient_id
    FROM   patient_slice_diff
    WHERE  slice_interval_diff IS NOT NULL
    ORDER BY slice_interval_diff DESC
    LIMIT 3
),
exposure_top3_patients AS (
    SELECT patient_id
    FROM   patient_exposure_diff
    WHERE  exposure_diff IS NOT NULL
    ORDER BY exposure_diff DESC
    LIMIT 3
),

/* ------------------------------------------------------------------
   Series sizes (sum of instance sizes) in MiB
-------------------------------------------------------------------*/
series_sizes AS (
    SELECT
        patient_id,
        series_uid,
        SUM(instance_size_bytes) / 1048576.0 AS series_size_mib
    FROM ct_nlst
    GROUP BY patient_id, series_uid
),

/* ------------------------------------------------------------------
   Average series size per group of patients
-------------------------------------------------------------------*/
avg_series_slice AS (
    SELECT
        'Top 3 by Slice Interval'        AS group_label,
        ROUND(AVG(series_size_mib), 4)   AS avg_series_size_mib
    FROM series_sizes
    WHERE patient_id IN (SELECT patient_id FROM slice_top3_patients)
),
avg_series_exposure AS (
    SELECT
        'Top 3 by Max Exposure'          AS group_label,
        ROUND(AVG(series_size_mib), 4)   AS avg_series_size_mib
    FROM series_sizes
    WHERE patient_id IN (SELECT patient_id FROM exposure_top3_patients)
)

/* ------------------------------------------------------------------
   Final combined output
-------------------------------------------------------------------*/
SELECT * FROM avg_series_slice
UNION ALL
SELECT * FROM avg_series_exposure;