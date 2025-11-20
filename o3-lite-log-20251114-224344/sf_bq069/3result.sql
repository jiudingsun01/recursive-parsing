/* ============================================================
   Report of qualified CT series  (see task description)
   Snowflake SQL
============================================================ */

WITH
/* ------------------------------------------------------------
   1)  Base filtering  (no NLST, no JPEG-compressed, no localizer)
------------------------------------------------------------- */
base AS (
    SELECT
        "SeriesInstanceUID",
        "SOPInstanceUID",
        "StudyInstanceUID",
        "PatientID",
        "SeriesNumber",
        "ImageOrientationPatient",
        "PixelSpacing",
        "ImagePositionPatient",
        "Rows",
        "Columns",
        "SliceThickness",
        "Exposure",
        COALESCE("instance_size",0)  AS instance_size
    FROM IDC.IDC_V17."DICOM_ALL"
    WHERE "Modality" = 'CT'
      AND "collection_name" <> 'NLST'
      AND "TransferSyntaxUID" NOT IN (
            '1.2.840.10008.1.2.4.70',   -- JPEG Lossless
            '1.2.840.10008.1.2.4.51'    -- JPEG Baseline
          )
      AND UPPER(TO_VARCHAR("ImageType")) NOT LIKE '%LOCALIZER%'
),

/* ------------------------------------------------------------
   2)  Aggregate per series and compute quality-control metrics
------------------------------------------------------------- */
series_qc AS (
    SELECT
        "SeriesInstanceUID",
        MAX("SeriesNumber")                                    AS series_number,
        MAX("StudyInstanceUID")                                AS study_uid,
        MAX("PatientID")                                       AS patient_id,

        COUNT(*)                                               AS n_instances,
        COUNT(DISTINCT "SOPInstanceUID")                       AS n_sop,
        COUNT(DISTINCT TO_VARCHAR("ImagePositionPatient"))     AS n_pos,
        COUNT(DISTINCT TO_VARCHAR("ImageOrientationPatient"))  AS n_orient,
        COUNT(DISTINCT TO_VARCHAR("PixelSpacing"))             AS n_pixsp,
        COUNT(DISTINCT "Rows")                                 AS n_rows,
        COUNT(DISTINCT "Columns")                              AS n_cols,
        COUNT(DISTINCT "SliceThickness")                       AS n_slice_thk,
        COUNT(DISTINCT TO_VARCHAR("ImagePositionPatient"[0]::string)) AS n_pos_x,
        COUNT(DISTINCT TO_VARCHAR("ImagePositionPatient"[1]::string)) AS n_pos_y,

        /* dot products (absolute) of cross product with [0,0,1] */
        MIN(ABS(
            TRY_TO_DOUBLE("ImageOrientationPatient"[0]::string) * TRY_TO_DOUBLE("ImageOrientationPatient"[4]::string) -
            TRY_TO_DOUBLE("ImageOrientationPatient"[1]::string) * TRY_TO_DOUBLE("ImageOrientationPatient"[3]::string)
        ))                                                     AS min_abs_dot,
        MAX(ABS(
            TRY_TO_DOUBLE("ImageOrientationPatient"[0]::string) * TRY_TO_DOUBLE("ImageOrientationPatient"[4]::string) -
            TRY_TO_DOUBLE("ImageOrientationPatient"[1]::string) * TRY_TO_DOUBLE("ImageOrientationPatient"[3]::string)
        ))                                                     AS max_abs_dot,

        /* exposure stats */
        COUNT(DISTINCT "Exposure")                             AS n_exposure,
        MAX(TRY_TO_DOUBLE("Exposure"))                         AS exposure_max,
        MIN(TRY_TO_DOUBLE("Exposure"))                         AS exposure_min,

        /* total bytes */
        SUM(instance_size)                                     AS tot_bytes
    FROM base
    GROUP BY "SeriesInstanceUID"
),

/* ------------------------------------------------------------
   3)  Slice-to-slice Z-spacing differences
------------------------------------------------------------- */
z_values AS (
    SELECT DISTINCT
        "SeriesInstanceUID",
        TRY_TO_DOUBLE("ImagePositionPatient"[2]::string) AS z
    FROM base
    WHERE "ImagePositionPatient"[2] IS NOT NULL
),
z_lead AS (
    SELECT
        "SeriesInstanceUID",
        z,
        LEAD(z) OVER (PARTITION BY "SeriesInstanceUID" ORDER BY z) AS z_next
    FROM z_values
),
z_diff AS (
    SELECT
        "SeriesInstanceUID",
        ABS(z_next - z) AS z_delta
    FROM z_lead
    WHERE z_next IS NOT NULL
),
z_stats AS (
    SELECT
        "SeriesInstanceUID",
        MAX(z_delta) AS max_z_diff,
        MIN(z_delta) AS min_z_diff
    FROM z_diff
    GROUP BY "SeriesInstanceUID"
),

/* ------------------------------------------------------------
   4)  Combine metrics & apply geometric / consistency filters
------------------------------------------------------------- */
qualified AS (
    SELECT
        s."SeriesInstanceUID"                               AS series_uid,
        s.series_number,
        s.study_uid,
        s.patient_id,
        s.max_abs_dot                                       AS max_dot_product,
        s.n_sop                                             AS n_sop_instances,
        s.n_slice_thk                                       AS n_distinct_slice_thk,
        z.max_z_diff                                        AS slice_intv_max,
        z.min_z_diff                                        AS slice_intv_min,
        (z.max_z_diff - z.min_z_diff)                       AS slice_intv_tol,
        s.n_exposure                                        AS n_distinct_exposure,
        s.exposure_max,
        s.exposure_min,
        (s.exposure_max - s.exposure_min)                   AS exposure_range,
        ROUND(s.tot_bytes / 1048576.0, 4)                   AS series_size_mib
    FROM series_qc s
    JOIN z_stats z
      ON z."SeriesInstanceUID" = s."SeriesInstanceUID"
    WHERE
          s.n_orient = 1
      AND s.n_pixsp  = 1
      AND s.n_rows   = 1
      AND s.n_cols   = 1
      AND s.n_pos    = s.n_sop
      AND s.n_pos_x  = 1
      AND s.n_pos_y  = 1
      AND s.min_abs_dot >= 0.99
      AND s.max_abs_dot <= 1.01
)

/* ------------------------------------------------------------
   5)  Final ordered output
------------------------------------------------------------- */
SELECT
    series_uid                              AS "SeriesInstanceUID",
    series_number                           AS "SeriesNumber",
    study_uid                               AS "StudyInstanceUID",
    patient_id                              AS "PatientID",
    max_dot_product                         AS "MaxDotProduct",
    n_sop_instances                         AS "NumSOPInstances",
    n_distinct_slice_thk                    AS "NumDistinctSliceThickness",
    slice_intv_max                          AS "MaxSliceIntervalDiff",
    slice_intv_min                          AS "MinSliceIntervalDiff",
    slice_intv_tol                          AS "SliceIntervalTolerance",
    n_distinct_exposure                     AS "NumDistinctExposure",
    exposure_max                            AS "MaxExposure",
    exposure_min                            AS "MinExposure",
    exposure_range                          AS "ExposureRange",
    series_size_mib                         AS "SeriesSize_MiB"
FROM qualified
ORDER BY
      slice_intv_tol DESC,
      exposure_range DESC,
      series_uid     DESC;