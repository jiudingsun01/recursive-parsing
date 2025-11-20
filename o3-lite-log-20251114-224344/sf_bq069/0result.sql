/* ================================================================
   Report of qualified CT series (Snowflake SQL)
================================================================ */
WITH base AS (  -------------------------------------------------------
    -- 1.  Select CT instances not in NLST, not JPEG-compressed,
    --     and not localizer images
    -------------------------------------------------------------------
    SELECT *
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "Modality" = 'CT'
      AND "collection_name" <> 'NLST'
      AND "TransferSyntaxUID" NOT IN ('1.2.840.10008.1.2.4.70',   -- JPEG Lossless
                                      '1.2.840.10008.1.2.4.51')   -- JPEG Baseline
      AND UPPER(TO_VARCHAR("ImageType")) NOT LIKE '%LOCALIZER%'
),

per_instance AS ( ------------------------------------------------------
    -- 2.  Derive per-instance values for later checks
    -------------------------------------------------------------------
    SELECT
        "SOPInstanceUID",
        "SeriesInstanceUID",
        "SeriesNumber",
        "StudyInstanceUID",
        "PatientID",
        "instance_size",
        "Rows",
        "Columns",
        "SliceThickness",
        "Exposure",
        TRY_TO_NUMBER("Exposure")                                AS exp_val,

        /* strings for equality tests */
        TO_VARCHAR("PixelSpacing")                                AS ps_str,
        TO_VARCHAR("ImageOrientationPatient")                     AS io_str,
        TO_VARCHAR("ImagePositionPatient")                        AS ipp_str,
        CONCAT(TO_VARCHAR("ImagePositionPatient"[0]), ',', 
               TO_VARCHAR("ImagePositionPatient"[1]))             AS pos_xy_str,

        /* Dot product between (row×col) and [0,0,1] */
        ABS( ("ImageOrientationPatient"[0]::FLOAT) * ("ImageOrientationPatient"[4]::FLOAT)
           - ("ImageOrientationPatient"[1]::FLOAT) * ("ImageOrientationPatient"[3]::FLOAT) )
                                                                  AS dot_prod,

        /* z-coordinate */
        ("ImagePositionPatient"[2]::FLOAT)                        AS zpos
    FROM base
),

slice_diffs AS (  ------------------------------------------------------
    -- 3. Compute slice-to-slice spacing (Δz) within each series
    -------------------------------------------------------------------
    SELECT
        "SeriesInstanceUID",
        ABS( zpos - LAG(zpos) OVER (PARTITION BY "SeriesInstanceUID"
                                    ORDER BY zpos) )               AS dz
    FROM per_instance
),

slice_stats AS (  ------------------------------------------------------
    -- 4.  Min / Max Δz and tolerance per series
    -------------------------------------------------------------------
    SELECT
        "SeriesInstanceUID",
        MIN(dz)                                AS min_slice_int,
        MAX(dz)                                AS max_slice_int,
        MAX(dz) - MIN(dz)                      AS tol_slice_int
    FROM slice_diffs
    WHERE dz IS NOT NULL                       -- skip first slice
    GROUP BY "SeriesInstanceUID"
),

series_agg AS (   ------------------------------------------------------
    -- 5. Aggregate per-series stats
    -------------------------------------------------------------------
    SELECT
        "SeriesInstanceUID",
        MAX("SeriesNumber")                            AS SeriesNumber,
        MAX("StudyInstanceUID")                        AS StudyInstanceUID,
        MAX("PatientID")                               AS PatientID,

        MAX(dot_prod)                                  AS max_dot_product,
        COUNT(*)                                       AS num_instances,

        COUNT(DISTINCT "SliceThickness")               AS num_distinct_slice_thickness,
        COUNT(DISTINCT io_str)                         AS distinct_orientations,
        COUNT(DISTINCT ps_str)                         AS distinct_pixel_spacing,
        COUNT(DISTINCT ipp_str)                        AS distinct_ipp,
        COUNT(DISTINCT pos_xy_str)                     AS distinct_posxy,

        MIN("Rows")                                    AS min_rows,
        MAX("Rows")                                    AS max_rows,
        MIN("Columns")                                 AS min_cols,
        MAX("Columns")                                 AS max_cols,

        SUM("instance_size")                           AS total_bytes,

        COUNT(DISTINCT exp_val)                        AS num_distinct_exposure,
        MAX(exp_val)                                   AS max_exposure,
        MIN(exp_val)                                   AS min_exposure
    FROM per_instance
    GROUP BY "SeriesInstanceUID"
),

geometry_ok AS (  ------------------------------------------------------
    -- 6.  Apply geometry consistency filters
    -------------------------------------------------------------------
    SELECT *
    FROM series_agg
    WHERE distinct_orientations   = 1
      AND distinct_pixel_spacing  = 1
      AND min_rows                = max_rows
      AND min_cols                = max_cols
      AND distinct_ipp            = num_instances
      AND distinct_posxy          = 1
      AND max_dot_product BETWEEN 0.99 AND 1.01
)

/* ---------------------------------------------------------------------
   7.  Final report
------------------------------------------------------------------------ */
SELECT
    g."SeriesInstanceUID",
    g.SeriesNumber,
    g.StudyInstanceUID,
    g.PatientID,

    ROUND(g.max_dot_product, 4)                        AS max_dot_product,
    g.num_instances,
    g.num_distinct_slice_thickness,

    ROUND(sl.max_slice_int, 4)                         AS max_slice_interval,
    ROUND(sl.min_slice_int, 4)                         AS min_slice_interval,
    ROUND(sl.tol_slice_int, 4)                         AS slice_interval_tolerance,

    g.num_distinct_exposure,
    ROUND(g.max_exposure, 4)                           AS max_exposure,
    ROUND(g.min_exposure, 4)                           AS min_exposure,
    ROUND(g.max_exposure - g.min_exposure, 4)          AS exposure_diff,

    ROUND(g.total_bytes / 1048576, 4)                  AS series_size_mib
FROM geometry_ok g
JOIN slice_stats sl
  ON g."SeriesInstanceUID" = sl."SeriesInstanceUID"
ORDER BY
    slice_interval_tolerance DESC,
    exposure_diff           DESC,
    g."SeriesInstanceUID"   DESC;