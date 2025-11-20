/*  Report of CT image series satisfying geometry & quality constraints                                 */
/*  - excludes NLST collection & JPEG-compressed or localizer series                                     */
/*  - keeps only series having single orientation / pixel-spacing,                                     */
/*    consistent slice locations, rows/columns, and near-axial orientation                               */
/*  - computes requested geometric, exposure and size statistics                                         */
/*  Snowflake dialect                                                                                    */
WITH inst AS (      ------------------------------------------------------------- 1. pick qualified CT instances
    SELECT
        "SeriesInstanceUID",
        "SeriesNumber",
        "StudyInstanceUID",
        "PatientID",
        "SOPInstanceUID",
        "TransferSyntaxUID",
        "ImageType",
        "ImageOrientationPatient",
        "ImagePositionPatient",
        "PixelSpacing",
        "Rows",
        "Columns",
        "instance_size",
        "Exposure",
        "SliceThickness",
        /* orientation components needed for dot-product */
        TRY_CAST("ImageOrientationPatient"[0]::STRING AS FLOAT) AS r1,
        TRY_CAST("ImageOrientationPatient"[1]::STRING AS FLOAT) AS r2,
        TRY_CAST("ImageOrientationPatient"[3]::STRING AS FLOAT) AS c1,
        TRY_CAST("ImageOrientationPatient"[4]::STRING AS FLOAT) AS c2
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "Modality"                =  'CT'
      AND "collection_name"        <>  'NLST'
      AND "TransferSyntaxUID" NOT IN ('1.2.840.10008.1.2.4.70',      -- JPEG Lossless
                                      '1.2.840.10008.1.2.4.51')      -- JPEG Baseline
      AND UPPER(CAST("ImageType" AS STRING)) NOT LIKE '%LOCALIZER%'  -- skip localizers
),
inst_with_dot AS (  ------------------------------------------------------------ 2. dot-product per instance
    SELECT  *,
            ABS( (r1 * c2) - (r2 * c1) )                 AS dot_product   -- z-component of normal
    FROM    inst
    WHERE   r1 IS NOT NULL AND r2 IS NOT NULL            -- ensure vectors present
            AND c1 IS NOT NULL AND c2 IS NOT NULL
),
series_base AS (    ------------------------------------------------------------ 3. basic per-series stats
    SELECT
        "SeriesInstanceUID",
        ANY_VALUE("SeriesNumber")       AS series_number,
        ANY_VALUE("StudyInstanceUID")   AS study_uid,
        ANY_VALUE("PatientID")          AS patient_id,
        MAX(dot_product)                AS max_dot_product,
        COUNT(*)                        AS num_instances,
        COUNT(DISTINCT "ImagePositionPatient"::STRING)     AS num_positions,
        COUNT(DISTINCT "ImageOrientationPatient"::STRING)  AS num_orientations,
        COUNT(DISTINCT "PixelSpacing"::STRING)             AS num_pixel_spacings,
        COUNT(DISTINCT "Rows")          AS num_rows,
        COUNT(DISTINCT "Columns")       AS num_cols,
        SUM("instance_size")            AS total_bytes
    FROM inst_with_dot
    GROUP BY "SeriesInstanceUID"
),
first2 AS (          ----------------------------------------------------------- 4. identical XY check
    SELECT
        "SeriesInstanceUID",
        COUNT(DISTINCT CONCAT(
                  "ImagePositionPatient"[0]::STRING, ',',
                  "ImagePositionPatient"[1]::STRING))    AS num_first2
    FROM inst_with_dot
    GROUP BY "SeriesInstanceUID"
),
z_positions AS (     ----------------------------------------------------------- 5. distinct z positions
    SELECT DISTINCT
        "SeriesInstanceUID",
        TRY_CAST("ImagePositionPatient"[2]::STRING AS FLOAT)  AS z_pos
    FROM inst_with_dot
),
z_sorted AS (        ----------------------------------------------------------- 6. order positions
    SELECT
        "SeriesInstanceUID",
        z_pos,
        ROW_NUMBER() OVER (PARTITION BY "SeriesInstanceUID" ORDER BY z_pos) AS rn
    FROM z_positions
),
z_diff AS (          ----------------------------------------------------------- 7. consecutive spacings
    SELECT
        a."SeriesInstanceUID",
        ABS(b.z_pos - a.z_pos)                              AS z_interval
    FROM z_sorted a
    JOIN z_sorted b
      ON a."SeriesInstanceUID" = b."SeriesInstanceUID"
     AND b.rn = a.rn + 1
),
z_agg AS (           ----------------------------------------------------------- 8. slice interval stats
    SELECT
        "SeriesInstanceUID",
        MAX(z_interval) AS max_z_interval,
        MIN(z_interval) AS min_z_interval,
        MAX(z_interval) - MIN(z_interval) AS tolerance
    FROM z_diff
    GROUP BY "SeriesInstanceUID"
),
slice_agg AS (       ----------------------------------------------------------- 9. slice-thickness stats
    SELECT
        "SeriesInstanceUID",
        COUNT(DISTINCT "SliceThickness") AS num_slice_thickness
    FROM inst_with_dot
    GROUP BY "SeriesInstanceUID"
),
exposure_agg AS (    ----------------------------------------------------------- 10. exposure stats
    SELECT
        "SeriesInstanceUID",
        COUNT(DISTINCT TRY_CAST("Exposure" AS FLOAT))             AS num_distinct_exposure,
        MAX(TRY_CAST("Exposure" AS FLOAT))                        AS max_exposure,
        MIN(TRY_CAST("Exposure" AS FLOAT))                        AS min_exposure,
        MAX(TRY_CAST("Exposure" AS FLOAT)) - MIN(TRY_CAST("Exposure" AS FLOAT)) AS exposure_range
    FROM inst_with_dot
    WHERE "Exposure" IS NOT NULL
    GROUP BY "SeriesInstanceUID"
),
qualified AS (       ----------------------------------------------------------- 11. apply all geometry rules
    SELECT
        sb."SeriesInstanceUID"                            AS series_uid,
        sb.series_number,
        sb.study_uid,
        sb.patient_id,
        sb.max_dot_product,
        sb.num_instances,
        st.num_slice_thickness,
        za.max_z_interval,
        za.min_z_interval,
        za.tolerance,
        ea.num_distinct_exposure,
        ea.max_exposure,
        ea.min_exposure,
        ea.exposure_range,
        ROUND(sb.total_bytes / 1024 / 1024, 4)            AS series_size_mib
    FROM   series_base sb
    LEFT JOIN first2       f2 ON sb."SeriesInstanceUID" = f2."SeriesInstanceUID"
    LEFT JOIN z_agg        za ON sb."SeriesInstanceUID" = za."SeriesInstanceUID"
    LEFT JOIN slice_agg    st ON sb."SeriesInstanceUID" = st."SeriesInstanceUID"
    LEFT JOIN exposure_agg ea ON sb."SeriesInstanceUID" = ea."SeriesInstanceUID"
    WHERE sb.num_instances        = sb.num_positions      -- position count matches instance count
      AND sb.num_orientations     = 1                     -- single orientation
      AND sb.num_pixel_spacings   = 1                     -- single pixel spacing
      AND sb.num_rows             = 1                     -- uniform rows
      AND sb.num_cols             = 1                     -- uniform columns
      AND f2.num_first2           = 1                     -- identical first two position components
      AND sb.max_dot_product BETWEEN 0.99 AND 1.01        -- near-unity dot product (±0.01)
)
SELECT *
FROM   qualified
ORDER BY tolerance DESC, exposure_range DESC, series_uid DESC;