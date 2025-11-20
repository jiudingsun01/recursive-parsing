/* --------------------------------------------------------------
   CT series quality-checked & summarised (non-NLST, no JPEG, no
   localisers).  All geometry / consistency rules applied.
---------------------------------------------------------------- */
WITH inst AS (   /* 1.  instance-level pre-filter  */
    SELECT
        "SeriesInstanceUID",
        "SeriesNumber",
        "StudyInstanceUID",
        "PatientID",
        "Rows",
        "Columns",

        TRY_TO_NUMBER("SliceThickness")               AS slice_thickness_val,
        TRY_TO_NUMBER("Exposure")                     AS exposure_val,
        "instance_size",

        /* String representations used for equality checks        */
        TO_VARCHAR("ImageOrientationPatient")         AS orientation_str,
        TO_VARCHAR("PixelSpacing")                    AS pixel_spacing_str,
        TO_VARCHAR("ImagePositionPatient")            AS position_str,

        /* First two components of position, as one string key    */
        ARRAY_TO_STRING(
            ARRAY_CONSTRUCT(
                TO_VARCHAR("ImagePositionPatient"[0]),
                TO_VARCHAR("ImagePositionPatient"[1])
            ), ','
        )                                             AS pos_first_two_str,

        /* z-coordinate                                          */
        TRY_TO_NUMBER( TO_VARCHAR("ImagePositionPatient"[2]) )  AS z_pos,

        /* | (row × col) · [0,0,1] |  = | r0*c1 − r1*c0 |         */
        ABS(
            TRY_TO_NUMBER(TO_VARCHAR("ImageOrientationPatient"[0]))
            * TRY_TO_NUMBER(TO_VARCHAR("ImageOrientationPatient"[4]))
          - TRY_TO_NUMBER(TO_VARCHAR("ImageOrientationPatient"[1]))
            * TRY_TO_NUMBER(TO_VARCHAR("ImageOrientationPatient"[3]))
        )                                             AS nz_abs
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "Modality" = 'CT'
      AND ( "collection_name" IS NULL OR "collection_name" <> 'NLST')
      AND "TransferSyntaxUID" NOT IN ( '1.2.840.10008.1.2.4.70',
                                       '1.2.840.10008.1.2.4.51')
      AND NOT LOWER(TO_VARCHAR("ImageType")) LIKE '%localizer%'
),
/* 2.  slice-to-slice spacing (Δz) per series                     */
inst_with_delta AS (
    SELECT
        i.*,
        ABS(
            i.z_pos
          - LAG(i.z_pos) OVER (PARTITION BY i."SeriesInstanceUID"
                               ORDER BY i.z_pos)
        ) AS z_delta
    FROM inst i
),
/* 3.  per-series aggregation & QC helpers                        */
series_stats AS (
    SELECT
        "SeriesInstanceUID",

        MIN("SeriesNumber")                         AS series_number,
        MIN("StudyInstanceUID")                     AS study_uid,
        MIN("PatientID")                            AS patient_id,

        MAX(nz_abs)                                 AS max_dot_product,
        COUNT(*)                                    AS total_instances,

        COUNT(DISTINCT slice_thickness_val)         AS distinct_slice_thickness_cnt,

        MAX(z_delta)                                AS max_slice_interval_diff,
        MIN(z_delta)                                AS min_slice_interval_diff,
        MAX(z_delta) - MIN(z_delta)                 AS slice_interval_tolerance,

        COUNT(DISTINCT exposure_val)                AS distinct_exposure_cnt,
        MAX(exposure_val)                           AS max_exposure_value,
        MIN(exposure_val)                           AS min_exposure_value,
        MAX(exposure_val) - MIN(exposure_val)       AS exposure_range,

        SUM("instance_size")/1048576                AS series_size_mib,

        /* QC helper counts */
        COUNT(DISTINCT orientation_str)             AS orientation_cnt,
        COUNT(DISTINCT pixel_spacing_str)           AS pixel_spacing_cnt,
        COUNT(DISTINCT position_str)                AS position_distinct_cnt,
        COUNT(DISTINCT pos_first_two_str)           AS first_two_pos_distinct_cnt,
        COUNT(DISTINCT "Rows")                      AS rows_cnt,
        COUNT(DISTINCT "Columns")                   AS cols_cnt
    FROM inst_with_delta
    GROUP BY "SeriesInstanceUID"
),
/* 4.  retain only qualified series                               */
qualified_series AS (
    SELECT *
    FROM series_stats
    WHERE orientation_cnt             = 1
      AND pixel_spacing_cnt           = 1
      AND total_instances             = position_distinct_cnt
      AND first_two_pos_distinct_cnt  = 1
      AND rows_cnt                    = 1
      AND cols_cnt                    = 1
      AND max_dot_product            >= 0.99      -- 1 ± 0.01
)
/* 5.  final report                                                */
SELECT
    "SeriesInstanceUID"                        AS "series_uid",
    series_number                              AS "series_number",
    study_uid                                  AS "study_uid",
    patient_id                                 AS "patient_id",
    ROUND(max_dot_product, 4)                  AS "max_dot_product",
    total_instances                            AS "sop_instance_count",
    distinct_slice_thickness_cnt               AS "distinct_slice_thickness_cnt",
    ROUND(max_slice_interval_diff, 4)          AS "max_slice_interval_diff",
    ROUND(min_slice_interval_diff, 4)          AS "min_slice_interval_diff",
    ROUND(slice_interval_tolerance, 4)         AS "slice_interval_tolerance",
    distinct_exposure_cnt                      AS "distinct_exposure_cnt",
    ROUND(max_exposure_value, 4)               AS "max_exposure_value",
    ROUND(min_exposure_value, 4)               AS "min_exposure_value",
    ROUND(exposure_range, 4)                   AS "exposure_range",
    ROUND(series_size_mib, 4)                  AS "series_size_mib"
FROM qualified_series
ORDER BY
    slice_interval_tolerance DESC,
    exposure_range           DESC,
    "series_uid"             DESC;