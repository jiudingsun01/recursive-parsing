/* -------------------------------------------------
   Report of qualified CT series in IDC.IDC_V17.DICOM_ALL
   ------------------------------------------------- */
WITH base AS (   -- 1.  Instance-level pre-filtering
    SELECT
        "SeriesInstanceUID",
        "SeriesNumber",
        "StudyInstanceUID",
        "PatientID",
        "SOPInstanceUID",
        "instance_size",
        "SliceThickness",
        "Rows",
        "Columns",
        "ImageOrientationPatient",
        "ImagePositionPatient",
        "PixelSpacing",
        "Exposure",
        "ImageType"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "Modality" = 'CT'
      AND "collection_name" <> 'NLST'
      AND "TransferSyntaxUID" NOT IN ('1.2.840.10008.1.2.4.70',   -- JPEG-LS Lossless
                                      '1.2.840.10008.1.2.4.51')   -- JPEG Baseline
      -- exclude LOCALIZER series (search the concatenated ImageType string)
      AND UPPER("ImageType"::string) NOT LIKE '%LOCALIZER%'
), enriched AS (   -- 2.  Add helper columns
    SELECT
        *,
        /* stringified attributes for equality tests */
        TO_VARCHAR("ImageOrientationPatient")  AS ori_str,
        TO_VARCHAR("PixelSpacing")             AS pixsp_str,
        TO_VARCHAR("ImagePositionPatient")     AS ipp_str,

        /* orientation vectors */
        ("ImageOrientationPatient"[0])::FLOAT AS a1,
        ("ImageOrientationPatient"[1])::FLOAT AS a2,
        ("ImageOrientationPatient"[2])::FLOAT AS a3,
        ("ImageOrientationPatient"[3])::FLOAT AS b1,
        ("ImageOrientationPatient"[4])::FLOAT AS b2,
        ("ImageOrientationPatient"[5])::FLOAT AS b3,

        /* position components */
        ("ImagePositionPatient"[0])::FLOAT AS x_pos,
        ("ImagePositionPatient"[1])::FLOAT AS y_pos,
        ("ImagePositionPatient"[2])::FLOAT AS z_pos,

        /* numeric conversions */
        NULLIF("Exposure", '')::FLOAT        AS exposure_val,
        NULLIF("SliceThickness", '')::FLOAT  AS slice_thick_val
    FROM base
), geom AS (      -- 3.  Geometric calculations
    SELECT
        e.*,
        /* cross product of orientation vectors (a × b) */
        (a2*b3 - a3*b2)                      AS cx,
        (a3*b1 - a1*b3)                      AS cy,
        (a1*b2 - a2*b1)                      AS cz
    FROM enriched e
), geom_dot AS (   -- 4.  Dot product with Z-axis
    SELECT
        g.*,
        -- norm of cross product
        SQRT( POWER(cx,2) + POWER(cy,2) + POWER(cz,2) )          AS c_norm,
        /* |dot| between normal & [0,0,1] */
        CASE
            WHEN SQRT( POWER(cx,2) + POWER(cy,2) + POWER(cz,2) ) = 0
                THEN NULL
            ELSE ABS( cz / SQRT( POWER(cx,2) + POWER(cy,2) + POWER(cz,2) ) )
        END                                                     AS abs_dot_z
    FROM geom g
), series_geom_chk AS (  -- 5.  Series-level consistency
    SELECT
        "SeriesInstanceUID",
        COUNT(*)                                   AS n_inst,
        COUNT(DISTINCT "SOPInstanceUID")           AS n_sop,
        COUNT(DISTINCT ori_str)                    AS n_orient,
        COUNT(DISTINCT pixsp_str)                  AS n_pixsp,
        COUNT(DISTINCT ipp_str)                    AS n_ipp,
        COUNT(DISTINCT TO_VARCHAR(x_pos)||','||TO_VARCHAR(y_pos)) AS n_xy,
        COUNT(DISTINCT "Rows")                     AS n_rows,
        COUNT(DISTINCT "Columns")                  AS n_cols,
        MAX(abs_dot_z)                             AS max_dot
    FROM geom_dot
    GROUP BY "SeriesInstanceUID"
    HAVING n_orient = 1
       AND n_pixsp  = 1
       AND n_inst   = n_ipp
       AND n_xy     = 1
       AND n_rows   = 1
       AND n_cols   = 1
       AND max_dot BETWEEN 0.99 AND 1.01
), slice_stats AS (      -- 6.  Slice interval statistics
    SELECT
        d."SeriesInstanceUID",
        MIN(dz) AS min_dz,
        MAX(dz) AS max_dz
    FROM (
        SELECT
            "SeriesInstanceUID",
            ABS( LEAD(z_pos) OVER (PARTITION BY "SeriesInstanceUID"
                                   ORDER BY z_pos)
               - z_pos ) AS dz
        FROM geom_dot
    ) d
    WHERE dz IS NOT NULL
    GROUP BY d."SeriesInstanceUID"
), series_agg AS (       -- 7.  Aggregate results
    SELECT
        g."SeriesInstanceUID",
        MAX(g."SeriesNumber")                        AS "SeriesNumber",
        MAX(g."StudyInstanceUID")                    AS "StudyInstanceUID",
        MAX(g."PatientID")                           AS "PatientID",
        MAX(g.abs_dot_z)                             AS "Max_Dot_Product",
        COUNT(*)                                     AS "Num_SOP_Instances",
        COUNT(DISTINCT g.slice_thick_val)            AS "Distinct_SliceThickness_Count",
        ss.max_dz                                    AS "Max_Slice_Interval_Diff",
        ss.min_dz                                    AS "Min_Slice_Interval_Diff",
        (ss.max_dz - ss.min_dz)                      AS "Slice_Interval_Tolerance",
        COUNT(DISTINCT g.exposure_val)               AS "Distinct_Exposure_Count",
        MAX(g.exposure_val)                          AS "Max_Exposure",
        MIN(g.exposure_val)                          AS "Min_Exposure",
        (MAX(g.exposure_val) - MIN(g.exposure_val))  AS "Exposure_Range",
        ROUND( SUM(g."instance_size") / 1048576, 4)  AS "Series_Size_MiB"
    FROM geom_dot g
    JOIN series_geom_chk sg
      ON g."SeriesInstanceUID" = sg."SeriesInstanceUID"
    LEFT JOIN slice_stats ss
      ON g."SeriesInstanceUID" = ss."SeriesInstanceUID"
    GROUP BY g."SeriesInstanceUID",
             ss.max_dz,
             ss.min_dz
)
SELECT *
FROM series_agg
ORDER BY
    "Slice_Interval_Tolerance" DESC,
    "Exposure_Range"           DESC,
    "SeriesInstanceUID"        DESC;