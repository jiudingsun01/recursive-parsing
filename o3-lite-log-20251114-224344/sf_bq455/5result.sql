WITH filtered_instances AS (
    SELECT
        "SeriesInstanceUID",
        "SeriesNumber",
        "PatientID",
        "instance_size",
        "ImageOrientationPatient",
        "ImagePositionPatient",
        "PixelSpacing",
        "SliceThickness",
        "ExposureInmAs",
        "Rows",
        "Columns"
    FROM IDC.IDC_V17."DICOM_ALL"
    WHERE "Modality" = 'CT'
      AND LOWER("collection_id") <> 'nlst'                           -- exclude NLST collection
      AND "ImageType" IS NOT NULL
      AND UPPER("ImageType") NOT LIKE '%LOCALIZER%'                  -- exclude LOCALIZER series
      AND "TransferSyntaxUID" NOT IN (                               -- exclude JPEG-compressed
            '1.2.840.10008.1.2.4.70',
            '1.2.840.10008.1.2.4.51')
      AND "ImageOrientationPatient" IS NOT NULL
      AND "ImagePositionPatient"  IS NOT NULL
),
series_quality AS (
    SELECT
        "SeriesInstanceUID",
        MIN("SeriesNumber")                                   AS "SeriesNumber",
        MIN("PatientID")                                      AS "PatientID",
        SUM("instance_size")                                  AS total_bytes,
        COUNT(*)                                              AS img_cnt,
        COUNT(DISTINCT "ImageOrientationPatient")             AS ori_cnt,
        COUNT(DISTINCT "PixelSpacing")                        AS pixspace_cnt,
        COUNT(DISTINCT "SliceThickness")                      AS slicethk_cnt,
        COUNT(DISTINCT "ExposureInmAs")                       AS expo_cnt,
        COUNT(DISTINCT "Rows")                                AS rows_cnt,
        COUNT(DISTINCT "Columns")                             AS cols_cnt,
        COUNT(DISTINCT (("ImagePositionPatient")[2]::FLOAT))  AS zpos_cnt,
        MIN(( "ImageOrientationPatient")[0]::FLOAT)           AS o0,
        MIN(( "ImageOrientationPatient")[1]::FLOAT)           AS o1,
        MIN(( "ImageOrientationPatient")[3]::FLOAT)           AS o3,
        MIN(( "ImageOrientationPatient")[4]::FLOAT)           AS o4
    FROM filtered_instances
    GROUP BY "SeriesInstanceUID"
),
series_filtered AS (
    SELECT
        "SeriesInstanceUID",
        "SeriesNumber",
        "PatientID",
        total_bytes/1048576.0        AS series_size_mib
    FROM series_quality
    WHERE ori_cnt        = 1          -- single orientation
      AND pixspace_cnt   = 1          -- consistent pixel spacing
      AND slicethk_cnt   = 1          -- consistent slice thickness
      AND expo_cnt       <= 1         -- consistent exposure (or all NULL)
      AND rows_cnt       = 1          -- constant rows
      AND cols_cnt       = 1          -- constant columns
      AND img_cnt        = zpos_cnt   -- no duplicate slices
      AND ABS(o0 * o4 - o1 * o3) BETWEEN 0.99 AND 1.01 -- orientation cross-product Z within range
)
SELECT
    "SeriesInstanceUID",
    "SeriesNumber",
    "PatientID",
    ROUND(series_size_mib, 4) AS "SeriesSize_MiB"
FROM series_filtered
ORDER BY series_size_mib DESC
LIMIT 5;