WITH base AS (   -- 1)  preliminary filtering on modality / collection / compression / localizer
    SELECT  *
    FROM    IDC.IDC_V17.DICOM_ALL
    WHERE   "Modality" = 'CT'                                    -- CT only
        AND "collection_name" <> 'NLST'                          -- exclude NLST
        AND "TransferSyntaxUID" NOT IN (                         -- skip JPEG compressed
                '1.2.840.10008.1.2.4.70' ,                       -- JPEG-LS
                '1.2.840.10008.1.2.4.51' )                       -- JPEG baseline
        AND ( "ImageType" IS NULL                                 -- no LOCALIZER images
              OR NOT ILIKE("ImageType"::STRING , '%LOCALIZER%') )
),
inst AS (        -- 2) pick the numeric fields we need and derive geometry helpers
    SELECT
        "SeriesInstanceUID" ,
        "SeriesNumber"      ,
        "StudyInstanceUID"  ,
        "PatientID"         ,
        "SliceThickness"    ,
        "PixelSpacing"      ,
        "Rows"              ,
        "Columns"           ,
        "ImagePositionPatient" ,
        "ImageOrientationPatient",
        "Exposure"          ,
        "instance_size"     ,

        /* components of orientation (row & column directions) */
        TO_DOUBLE("ImageOrientationPatient"[0])  AS rx ,
        TO_DOUBLE("ImageOrientationPatient"[1])  AS ry ,
        TO_DOUBLE("ImageOrientationPatient"[2])  AS rz ,
        TO_DOUBLE("ImageOrientationPatient"[3])  AS cx ,
        TO_DOUBLE("ImageOrientationPatient"[4])  AS cy ,
        TO_DOUBLE("ImageOrientationPatient"[5])  AS cz ,

        /* first 2 components of ImagePositionPatient and the Z-coordinate */
        TO_DOUBLE("ImagePositionPatient"[0])     AS xp ,
        TO_DOUBLE("ImagePositionPatient"[1])     AS yp ,
        TO_DOUBLE("ImagePositionPatient"[2])     AS zp
    FROM base
),
geom AS (        -- 3) per–instance geometric calculations + inter-slice spacing
    SELECT
        i.* ,
        /* dot product between slice normal (cross(row, col)) and [0,0,1]  */
        ABS( (rx * cy) - (ry * cx) )                       AS z_dot ,

        /* slice-to-slice distance along Z (after sorting by Z)             */
        ABS( zp - LAG(zp) OVER (PARTITION BY "SeriesInstanceUID"
                                ORDER BY zp) )              AS z_diff
    FROM inst i
)
SELECT
    /* 1 */  "SeriesInstanceUID"                                        AS series_uid ,
    /* 2 */  MAX("SeriesNumber")                                        AS series_number ,
    /* 3 */  MAX("StudyInstanceUID")                                    AS study_uid ,
    /* 4 */  MAX("PatientID")                                           AS patient_id ,
    /* 5 */  MAX(z_dot)                                                 AS max_dot_product ,
    /* 6 */  COUNT(*)                                                   AS num_sop_instances ,
    /* 7 */  COUNT(DISTINCT "SliceThickness")                           AS distinct_slice_thickness ,
    /* 8 */  MAX(z_diff)                                                AS max_slice_interval_diff ,
           MIN(z_diff)                                                  AS min_slice_interval_diff ,
    /* 9 */  ( COALESCE(MAX(z_diff),0) - COALESCE(MIN(z_diff),0) )      AS slice_interval_tolerance ,
    /*10 */  COUNT(DISTINCT "Exposure")                                 AS distinct_exposure_values ,
    /*11 */  MAX(TRY_TO_DOUBLE("Exposure"))                             AS max_exposure ,
           MIN(TRY_TO_DOUBLE("Exposure"))                               AS min_exposure ,
    /*12 */ ( COALESCE(MAX(TRY_TO_DOUBLE("Exposure")),0)
            -COALESCE(MIN(TRY_TO_DOUBLE("Exposure")),0) )              AS exposure_range ,
    /*13 */ ROUND( SUM("instance_size") / 1048576 , 4)                  AS series_size_mib
FROM    geom
GROUP BY "SeriesInstanceUID"
HAVING
        /* identical geometry-defining attributes within the series */
        COUNT(DISTINCT "ImageOrientationPatient") = 1
    AND COUNT(DISTINCT "PixelSpacing")            = 1
    AND COUNT(DISTINCT "Rows")                    = 1
    AND COUNT(DISTINCT "Columns")                 = 1
    /* identical first two coords of ImagePositionPatient            */
    AND COUNT(DISTINCT xp) = 1
    AND COUNT(DISTINCT yp) = 1
    /* #instances equals #distinct positions                         */
    AND COUNT(*) = COUNT(DISTINCT "ImagePositionPatient"::STRING)
    /* orientation normal ~ ±1 wrt Z                                 */
    AND MIN(z_dot) >= 0.99
ORDER BY
      slice_interval_tolerance DESC ,
      exposure_range           DESC ,
      series_uid               DESC;