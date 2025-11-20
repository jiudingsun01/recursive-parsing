WITH img AS (   /* 1.  select CT instances that satisfy basic filters */
    SELECT
        "SeriesInstanceUID",
        "SeriesNumber",
        "PatientID",
        "instance_size",
        "Rows",
        "Columns",
        "PixelSpacing",
        "ImagePositionPatient",
        "ImageOrientationPatient",
        "ExposureInmAs"
    FROM IDC.IDC_V17."DICOM_ALL"
    WHERE "Modality" = 'CT'
      AND "collection_id" <> 'nlst'                                              -- exclude NLST
      AND ( "ImageType" IS NULL
            OR NOT (LOWER(TO_VARCHAR("ImageType")) LIKE '%localizer%') )         -- drop LOCALIZER
      AND "TransferSyntaxUID" NOT IN ('1.2.840.10008.1.2.4.70',
                                      '1.2.840.10008.1.2.4.51')                  -- exclude JPEG
),
series_stats AS (   /* 2. aggregate per series */
    SELECT
        "SeriesInstanceUID",
        MIN("SeriesNumber")                              AS "SeriesNumber",
        MIN("PatientID")                                 AS "PatientID",
        SUM("instance_size")                             AS series_size_bytes,
        COUNT(*)                                         AS n_images,
        COUNT(DISTINCT TO_VARCHAR("PixelSpacing"))       AS n_pixspace,
        COUNT(DISTINCT "ExposureInmAs")                  AS n_exposure_nonnull,
        COUNT(DISTINCT TO_VARCHAR("ImageOrientationPatient")) AS n_iop,
        COUNT(DISTINCT TO_VARCHAR("ImagePositionPatient"))    AS n_pos_unique,
        MIN("Rows")    AS min_rows, MAX("Rows") AS max_rows,
        MIN("Columns") AS min_cols, MAX("Columns") AS max_cols,
        /* extract orientation components (array indices 0,1,3,4) */
        MIN( ("ImageOrientationPatient"[0]::FLOAT) ) AS x1,
        MIN( ("ImageOrientationPatient"[1]::FLOAT) ) AS x2,
        MIN( ("ImageOrientationPatient"[3]::FLOAT) ) AS y1,
        MIN( ("ImageOrientationPatient"[4]::FLOAT) ) AS y2
    FROM img
    GROUP BY "SeriesInstanceUID"
),
valid AS (   /* 3. enforce consistency & geometric criteria */
    SELECT
        *,
        ABS(x1*y2 - x2*y1) AS z_cross
    FROM series_stats
    WHERE n_iop              = 1                 /* single orientation */
      AND n_pixspace         <= 1                /* uniform pixel spacing (or all NULL) */
      AND n_exposure_nonnull <= 1                /* uniform exposure if present */
      AND min_rows = max_rows                    /* constant rows */
      AND min_cols = max_cols                    /* constant columns */
      AND n_images = n_pos_unique                /* unique slice positions */
      AND ABS(z_cross) BETWEEN 0.99 AND 1.01     /* axial (or coronal/sagittal) alignment */
)
/* 4. top-5 largest series */
SELECT
    "SeriesInstanceUID",
    "SeriesNumber",
    "PatientID",
    ROUND(series_size_bytes/1048576.0, 2) AS "SeriesSize_MiB"
FROM valid
ORDER BY series_size_bytes DESC
LIMIT 5;