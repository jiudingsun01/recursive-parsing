WITH inst AS (   -- all CT instances from NLST collection with needed values
    SELECT
        "PatientID",
        "SeriesInstanceUID",
        "instance_size",
        TRY_TO_DOUBLE("SpacingBetweenSlices")                AS slice_spacing,
        "ExposureInmAs"                                      AS exposure_mAs
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "collection_id" = 'nlst'
      AND "Modality" = 'CT'
), -------------------------------------------------------------------------
series_sizes AS (  -- total size (bytes) per series
    SELECT
        "PatientID",
        "SeriesInstanceUID",
        SUM("instance_size") AS series_bytes
    FROM inst
    GROUP BY
        "PatientID",
        "SeriesInstanceUID"
), -------------------------------------------------------------------------
slice_stats AS (   -- slice–interval spread per patient
    SELECT
        "PatientID",
        MAX(slice_spacing)                               AS max_slice_spacing,
        MIN(slice_spacing)                               AS min_slice_spacing,
        MAX(slice_spacing) - MIN(slice_spacing)          AS slice_diff
    FROM inst
    WHERE slice_spacing IS NOT NULL
    GROUP BY "PatientID"
), -------------------------------------------------------------------------
exposure_stats AS ( -- exposure spread per patient
    SELECT
        "PatientID",
        MAX(exposure_mAs)                                AS max_exposure,
        MIN(exposure_mAs)                                AS min_exposure,
        MAX(exposure_mAs) - MIN(exposure_mAs)            AS exposure_diff
    FROM inst
    WHERE exposure_mAs IS NOT NULL
    GROUP BY "PatientID"
), -------------------------------------------------------------------------
top_slice AS (      -- top-3 patients by slice interval difference
    SELECT "PatientID"
    FROM slice_stats
    ORDER BY slice_diff DESC
    LIMIT 3
), -------------------------------------------------------------------------
top_exposure AS (   -- top-3 patients by exposure difference
    SELECT "PatientID"
    FROM exposure_stats
    ORDER BY exposure_diff DESC
    LIMIT 3
), -------------------------------------------------------------------------
avg_slice AS (      -- average series size (MiB) for top slice-interval patients
    SELECT
        AVG(series_bytes / 1048576.0) AS avg_series_mib
    FROM series_sizes
    WHERE "PatientID" IN (SELECT "PatientID" FROM top_slice)
), -------------------------------------------------------------------------
avg_exposure AS (   -- average series size (MiB) for top exposure-difference patients
    SELECT
        AVG(series_bytes / 1048576.0) AS avg_series_mib
    FROM series_sizes
    WHERE "PatientID" IN (SELECT "PatientID" FROM top_exposure)
) ---------------------------------------------------------------------------
SELECT
    'Top 3 by Slice Interval' AS "Group",
    ROUND(avg_series_mib, 4)  AS "AverageSeriesSize_MiB"
FROM avg_slice

UNION ALL

SELECT
    'Top 3 by Max Exposure'   AS "Group",
    ROUND(avg_series_mib, 4)  AS "AverageSeriesSize_MiB"
FROM avg_exposure;