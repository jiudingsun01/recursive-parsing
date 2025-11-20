WITH base AS (
    /* --------------------------------------------------------------------
       Keep only CT instances that satisfy the per–instance constraints
       ------------------------------------------------------------------*/
    SELECT
        "SeriesInstanceUID",
        "SeriesNumber",
        "PatientID",
        "instance_size",
        /* z-coordinate (3rd element) from ImagePositionPatient */
        CAST(("ImagePositionPatient"[2]) AS DOUBLE)                 AS z_pos,
        /* whole orientation as text for uniqueness test            */
        TO_VARCHAR("ImageOrientationPatient")                       AS orient_str,
        /* |row⃗ × col⃗ |(z)  =  r0*c4 − r1*c3                       */
        ABS(
            CAST(("ImageOrientationPatient"[0]) AS DOUBLE) *
            CAST(("ImageOrientationPatient"[4]) AS DOUBLE) -
            CAST(("ImageOrientationPatient"[1]) AS DOUBLE) *
            CAST(("ImageOrientationPatient"[3]) AS DOUBLE)
        )                                                           AS orient_z_abs,
        /* stringify pixel spacing for equality check                */
        TO_VARCHAR("PixelSpacing")                                  AS px_sp_str,
        "Rows"                                                      AS n_rows,
        "Columns"                                                   AS n_cols,
        /* exposure value as text, NULL→literal so it still counts   */
        COALESCE(TO_VARCHAR("XRayTubeCurrentInmA"),
                 TO_VARCHAR("XRayTubeCurrent"),
                 'MISSING')                                         AS exposure_str
    FROM   IDC.IDC_V17."DICOM_ALL"
    WHERE  "Modality" = 'CT'
      AND  LOWER("collection_id") <> 'nlst'
      AND ( "ImageType" IS NULL
             OR POSITION('localizer' IN LOWER(TO_VARCHAR("ImageType"))) = 0 )
      AND  "TransferSyntaxUID" NOT IN ('1.2.840.10008.1.2.4.70',
                                       '1.2.840.10008.1.2.4.51')
      AND  "ImagePositionPatient"          IS NOT NULL
      AND  ARRAY_SIZE("ImagePositionPatient")  >= 3
      AND  "ImageOrientationPatient"       IS NOT NULL
      AND  ARRAY_SIZE("ImageOrientationPatient") = 6
      AND  "PixelSpacing"                  IS NOT NULL
      AND  ARRAY_SIZE("PixelSpacing")          = 2
), 

/* --------------------------------------------------------------------
   Slice-to-slice spacing (rounded) to ensure constant interval
   ------------------------------------------------------------------*/
z_diffs AS (
    SELECT
        "SeriesInstanceUID",
        ROUND(ABS(z_pos - LAG(z_pos) OVER (PARTITION BY "SeriesInstanceUID"
                                           ORDER BY z_pos)), 3)  AS dz_round
    FROM   base
    QUALIFY LAG(z_pos) OVER (PARTITION BY "SeriesInstanceUID" ORDER BY z_pos) IS NOT NULL
),

/* --------------------------------------------------------------------
   Aggregate quality metrics per series
   ------------------------------------------------------------------*/
series_qc AS (
    SELECT
        "SeriesInstanceUID",
        ANY_VALUE("SeriesNumber")                       AS series_number,
        ANY_VALUE("PatientID")                          AS patient_id,
        SUM("instance_size")/(1024*1024)                AS series_size_mib,
        COUNT(*)                                        AS n_images,
        COUNT(DISTINCT z_pos)                           AS n_unique_z,
        COUNT(DISTINCT orient_str)                      AS n_orient,
        MIN(orient_z_abs)                               AS min_orient_z,
        MAX(orient_z_abs)                               AS max_orient_z,
        COUNT(DISTINCT px_sp_str)                       AS n_pxsp,
        COUNT(DISTINCT n_rows)                          AS n_rows,
        COUNT(DISTINCT n_cols)                          AS n_cols,
        COUNT(DISTINCT exposure_str)                    AS n_exposure
    FROM   base
    GROUP  BY "SeriesInstanceUID"
),

/* --------------------------------------------------------------------
   Count distinct slice intervals per series
   ------------------------------------------------------------------*/
dz_stats AS (
    SELECT  "SeriesInstanceUID",
            COUNT(DISTINCT dz_round) AS n_dz
    FROM    z_diffs
    GROUP BY "SeriesInstanceUID"
)

/* --------------------------------------------------------------------
   Final selection of series fulfilling all constraints
   ------------------------------------------------------------------*/
SELECT
    sq."SeriesInstanceUID",
    sq.series_number         AS "SeriesNumber",
    sq.patient_id            AS "PatientID",
    ROUND(sq.series_size_mib, 2) AS "SeriesSize_MiB"
FROM   series_qc sq
LEFT JOIN dz_stats dz
       ON sq."SeriesInstanceUID" = dz."SeriesInstanceUID"
WHERE  sq.n_images          = sq.n_unique_z      /* no duplicate z positions          */
  AND  COALESCE(dz.n_dz,1)  = 1                  /* constant slice interval           */
  AND  sq.n_orient          = 1                  /* single orientation                */
  AND  sq.n_pxsp            = 1                  /* uniform pixel spacing             */
  AND  sq.n_rows            = 1                  /* uniform rows                      */
  AND  sq.n_cols            = 1                  /* uniform columns                   */
  AND  sq.n_exposure        = 1                  /* uniform exposure                  */
  AND  sq.min_orient_z BETWEEN 0.99 AND 1.01     /* axial/aligned plane check         */
  AND  sq.max_orient_z BETWEEN 0.99 AND 1.01
ORDER BY sq.series_size_mib DESC
LIMIT 5;