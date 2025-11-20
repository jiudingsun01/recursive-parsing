WITH per_series AS (   /*  aggregate series-level info and basic QC flags  */
    SELECT
        "SeriesInstanceUID",
        MAX("SeriesNumber")                                          AS series_number,
        MAX("PatientID")                                             AS patient_id,
        SUM("instance_size")                                         AS series_size_bytes,
        COUNT(*)                                                     AS num_images,

        /* disqualifying flags */
        MAX( IFF( POSITION('LOCALIZER' IN UPPER(TO_VARCHAR("ImageType"))) > 0 ,1,0) )  AS has_localizer,
        MAX( IFF( "TransferSyntaxUID" IN ('1.2.840.10008.1.2.4.70','1.2.840.10008.1.2.4.51'),1,0) ) AS has_jpeg,

        /* consistency counts                                                */
        COUNT(DISTINCT "ImageOrientationPatient")                    AS orientations_cnt,
        COUNT(DISTINCT TO_VARCHAR("PixelSpacing"))                   AS pixel_spacing_cnt,
        COUNT(DISTINCT "Rows")                                       AS rows_cnt,
        COUNT(DISTINCT "Columns")                                    AS cols_cnt,
        COUNT(DISTINCT "SpacingBetweenSlices")                       AS slice_spacing_cnt,
        COUNT(DISTINCT "XRayTubeCurrentInmA")                        AS xr_current_cnt,

        /* position uniqueness                                              */
        COUNT(DISTINCT TO_VARCHAR( ("ImagePositionPatient")[2] ))    AS z_pos_cnt,
        COUNT(DISTINCT CONCAT(
                 TO_VARCHAR( ("ImagePositionPatient")[0] ),',',
                 TO_VARCHAR( ("ImagePositionPatient")[1] ) ))        AS xy_pos_cnt,

        /* retain representative orientation for cross-product check        */
        MIN("ImageOrientationPatient")                               AS orientation
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "Modality" = 'CT'
      AND LOWER("collection_id") <> 'nlst'
      AND "TransferSyntaxUID" NOT IN ('1.2.840.10008.1.2.4.70','1.2.840.10008.1.2.4.51')
    GROUP BY "SeriesInstanceUID"
), filtered AS (         /* apply consistency filters                        */
    SELECT
        *,
        series_size_bytes / (1024*1024)                              AS series_size_mib
    FROM per_series
    WHERE has_localizer = 0
      AND has_jpeg      = 0
      AND orientations_cnt   = 1
      AND pixel_spacing_cnt  = 1
      AND rows_cnt           = 1
      AND cols_cnt           = 1
      AND slice_spacing_cnt  <= 1
      AND xr_current_cnt     <= 1
      AND z_pos_cnt          = num_images     /* no duplicate z positions   */
      AND xy_pos_cnt         = 1              /* constant x-y position       */
)
SELECT
    "SeriesInstanceUID",
    series_number,
    patient_id,
    ROUND(series_size_mib,2) AS series_size_mib
FROM (
    SELECT
        *,
        ABS(
            TO_DOUBLE( orientation[0] )*TO_DOUBLE( orientation[4] )
          - TO_DOUBLE( orientation[1] )*TO_DOUBLE( orientation[3] )
        ) AS cross_z
    FROM filtered
) q
WHERE cross_z BETWEEN 0.99 AND 1.01     /* enforce axial alignment          */
ORDER BY series_size_mib DESC
LIMIT 5;