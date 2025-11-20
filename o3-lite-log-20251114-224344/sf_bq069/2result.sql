/* ---------------------------------------------------------------
   CT series QA report (Snowflake)
   --------------------------------------------------------------- */
WITH filtered AS (               /* 1. instance-level pre-filters  */
    SELECT
        "PatientID",
        "StudyInstanceUID",
        "SeriesInstanceUID",
        "SeriesNumber",
        "SOPInstanceUID",
        "instance_size",
        "Rows",
        "Columns",
        "SliceThickness",
        "Exposure",
        TO_VARCHAR("Exposure")                       AS exp_txt,

        /* geometry attributes as strings for equality checks */
        TO_VARCHAR("ImageOrientationPatient")        AS iop_str,
        TO_VARCHAR("PixelSpacing")                   AS ps_str,
        TO_VARCHAR("ImagePositionPatient")           AS ipp_str,

        /* numeric components from orientation & position vectors */
        ("ImageOrientationPatient")[0]::FLOAT        AS r1,
        ("ImageOrientationPatient")[1]::FLOAT        AS r2,
        ("ImageOrientationPatient")[3]::FLOAT        AS c1,
        ("ImageOrientationPatient")[4]::FLOAT        AS c2,

        ("ImagePositionPatient")[0]::FLOAT           AS x0,
        ("ImagePositionPatient")[1]::FLOAT           AS y0,
        ("ImagePositionPatient")[2]::FLOAT           AS z0
    FROM  "IDC"."IDC_V17"."DICOM_ALL"
    WHERE "Modality" = 'CT'
      AND ( "collection_name" IS NULL OR "collection_name" <> 'NLST')
      AND "TransferSyntaxUID" NOT IN (
            '1.2.840.10008.1.2.4.70',   -- JPEG Lossless
            '1.2.840.10008.1.2.4.51'    -- JPEG Baseline
          )
      AND ( TO_VARCHAR("ImageType") IS NULL
            OR NOT ILIKE( TO_VARCHAR("ImageType"), '%LOCALIZER%' ) )
),  /* ----------------------------------------------------------- */
dot_and_diff AS (   /* 2. dot product & slice-spacing per instance */
    SELECT
        f.*,
        /* |dot(normal, [0,0,1])| where normal = row x col */
        ABS( r1 * c2 - r2 * c1 )                               AS dot_abs,

        /* slice-to-slice distance along z (needs ordering) */
        ABS( z0 - LAG(z0) OVER (PARTITION BY "SeriesInstanceUID"
                                ORDER BY z0) )                 AS z_diff
    FROM filtered f
),  /* ----------------------------------------------------------- */
slice_stats AS (           /* 3. min/max slice interval per series */
    SELECT
        "SeriesInstanceUID",
        MIN(z_diff)  AS min_z_diff,
        MAX(z_diff)  AS max_z_diff
    FROM dot_and_diff
    WHERE z_diff IS NOT NULL
    GROUP BY "SeriesInstanceUID"
),  /* ----------------------------------------------------------- */
series_agg AS (            /* 4. aggregate QA indicators per series */
    SELECT
        "SeriesInstanceUID"                              AS series_uid,
        MIN("SeriesNumber")                              AS series_number,
        MIN("StudyInstanceUID")                          AS study_uid,
        MIN("PatientID")                                 AS patient_id,

        COUNT(*)                                         AS num_instances,
        MAX(dot_abs)                                     AS max_dot_product,

        COUNT(DISTINCT iop_str)                          AS n_iop,
        COUNT(DISTINCT ps_str)                           AS n_ps,
        COUNT(DISTINCT ipp_str)                          AS n_ipp,
        COUNT(DISTINCT OBJECT_CONSTRUCT('x',x0,'y',y0))  AS n_xy,
        COUNT(DISTINCT "Rows")                           AS n_rows,
        COUNT(DISTINCT "Columns")                        AS n_cols,

        COUNT(DISTINCT "SliceThickness")                 AS n_slice_thickness,
        COUNT(DISTINCT exp_txt)                          AS n_exp_values,
        MAX(TRY_CAST(exp_txt AS FLOAT))                  AS max_exp,
        MIN(TRY_CAST(exp_txt AS FLOAT))                  AS min_exp,

        SUM("instance_size")/1048576.0                   AS series_size_mib
    FROM dot_and_diff
    GROUP BY "SeriesInstanceUID"
),  /* ----------------------------------------------------------- */
qualified AS (                 /* 5. retain only fully compliant  */
    SELECT
        sa.*,
        ss.max_z_diff,
        ss.min_z_diff,
        ss.max_z_diff - ss.min_z_diff          AS slice_interval_tol,
        sa.max_exp - sa.min_exp                AS exp_diff
    FROM series_agg sa
    JOIN slice_stats ss
      ON sa.series_uid = ss."SeriesInstanceUID"
    WHERE sa.n_iop       = 1          -- single orientation
      AND sa.n_ps        = 1          -- identical pixel spacing
      AND sa.n_rows      = 1          -- identical rows
      AND sa.n_cols      = 1          -- identical columns
      AND sa.n_ipp       = sa.num_instances  -- pos count matches
      AND sa.n_xy        = 1          -- constant x & y components
      AND sa.max_dot_product >= 0.99  -- axial (|dot| ≥ 0.99)
)
SELECT
    series_uid                         AS "SERIES_INSTANCE_UID",
    series_number                      AS "SERIES_NUMBER",
    study_uid                          AS "STUDY_INSTANCE_UID",
    patient_id                         AS "PATIENT_ID",

    ROUND(max_dot_product,4)           AS "MAX_DOT_PRODUCT",
    num_instances                      AS "NUM_SOP_INSTANCES",
    n_slice_thickness                  AS "N_SLICE_THICKNESS",

    ROUND(max_z_diff,4)                AS "MAX_SLICE_INTERVAL",
    ROUND(min_z_diff,4)                AS "MIN_SLICE_INTERVAL",
    ROUND(slice_interval_tol,4)        AS "SLICE_INTERVAL_TOLERANCE",

    n_exp_values                       AS "N_EXPOSURE_VALUES",
    ROUND(max_exp,4)                   AS "MAX_EXPOSURE",
    ROUND(min_exp,4)                   AS "MIN_EXPOSURE",
    ROUND(exp_diff,4)                  AS "EXPOSURE_DIFFERENCE",

    ROUND(series_size_mib,4)           AS "SERIES_SIZE_MIB"
FROM   qualified
ORDER BY slice_interval_tol DESC,
         exp_diff            DESC,
         series_uid          DESC;