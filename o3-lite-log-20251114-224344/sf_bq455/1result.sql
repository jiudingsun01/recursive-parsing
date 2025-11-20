WITH filtered AS (           -- 1.  keep only individual CT instances likely to qualify
    SELECT
        "SeriesInstanceUID",
        "SeriesNumber",
        "PatientID",
        "instance_size",
        "ImageOrientationPatient"          AS io,
        "PixelSpacing"                     AS ps,
        "ImagePositionPatient"             AS ipp,
        "SliceThickness"                   AS st,
        "Rows"                             AS rws,
        "Columns"                          AS cls
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "Modality" = 'CT'
      AND LOWER("collection_id") <> 'nlst'                                            -- exclude NLST
      AND ( "ImageType" IS NULL OR UPPER(TO_VARCHAR("ImageType")) NOT LIKE '%LOCALIZER%' )
      AND "TransferSyntaxUID" NOT IN ( '1.2.840.10008.1.2.4.70', '1.2.840.10008.1.2.4.51' ) -- no JPEG
      AND io IS NOT NULL AND ARRAY_SIZE(io) = 6
      AND ipp IS NOT NULL AND ARRAY_SIZE(ipp) = 3
      AND ps IS NOT NULL
),
series_agg AS (      -- 2.  aggregate by series and assess consistency
    SELECT
        "SeriesInstanceUID",
        ANY_VALUE("SeriesNumber")  AS "SeriesNumber",
        ANY_VALUE("PatientID")     AS "PatientID",
        SUM("instance_size")/1048576.0     AS series_size_mib,
        COUNT(*)                  AS n_images,
        COUNT(DISTINCT (ipp[2]::FLOAT))              AS n_z,
        COUNT(DISTINCT io)        AS orient_ct,
        COUNT(DISTINCT ps)        AS pixsp_ct,
        COUNT(DISTINCT st)        AS thick_ct,
        COUNT(DISTINCT rws)       AS rows_ct,
        COUNT(DISTINCT cls)       AS cols_ct,
        ANY_VALUE(io)             AS io_sample
    FROM filtered
    GROUP BY "SeriesInstanceUID"
),
series_ok AS (       -- 3.  apply consistency filters & compute orientation check
    SELECT
        "SeriesInstanceUID",
        "SeriesNumber",
        "PatientID",
        series_size_mib,
        -- z-component of cross-product of row & col direction vectors
        ABS( (io_sample[0]::FLOAT * io_sample[4]::FLOAT) -
             (io_sample[1]::FLOAT * io_sample[3]::FLOAT) )  AS z_cross
    FROM series_agg
    WHERE n_images = n_z         -- unique slice positions equals image count
      AND orient_ct = 1          -- single orientation per series
      AND pixsp_ct  = 1          -- consistent pixel spacing
      AND thick_ct  = 1          -- consistent slice thickness
      AND rows_ct   = 1          -- consistent rows
      AND cols_ct   = 1          -- consistent cols
      AND z_cross BETWEEN 0.95 AND 1.05   -- axial (or nearly axial) orientation
)
SELECT
    "SeriesInstanceUID",
    "SeriesNumber",
    "PatientID",
    ROUND(series_size_mib,2) AS "SeriesSizeMiB"
FROM series_ok
ORDER BY series_size_mib DESC
LIMIT 5;