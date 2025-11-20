WITH ct_instances AS (   /* 1.  Instance-level filters                                              */
    SELECT
        "SeriesInstanceUID",
        "SeriesNumber",
        "PatientID",
        "instance_size",
        "Rows"                                            AS img_rows,
        "Columns"                                         AS img_cols,
        /* round pixel-spacing components and turn into a single string for equality checks */
        CASE
            WHEN "PixelSpacing" IS NOT NULL
                 AND "PixelSpacing"[0] IS NOT NULL
                 AND "PixelSpacing"[1] IS NOT NULL
            THEN TO_VARCHAR(ROUND( ("PixelSpacing"[0])::FLOAT ,5))||','||
                 TO_VARCHAR(ROUND( ("PixelSpacing"[1])::FLOAT ,5))
            ELSE NULL
        END                                               AS pix_sp_str,
        ("ImagePositionPatient"[2])::FLOAT                AS z_pos,       /* z-coordinate */
        "ImageOrientationPatient"                         AS iop,
        ("ImageOrientationPatient"[0])::FLOAT             AS r1,
        ("ImageOrientationPatient"[1])::FLOAT             AS r2,
        ("ImageOrientationPatient"[3])::FLOAT             AS c1,
        ("ImageOrientationPatient"[4])::FLOAT             AS c2,
        "XRayTubeCurrentInmA"                             AS tube_current
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "Modality" = 'CT'
      AND "collection_id" <> 'nlst'                                       /* exclude NLST */
      AND "TransferSyntaxUID" NOT IN (                                    /* no JPEG compression */
            '1.2.840.10008.1.2.4.70',
            '1.2.840.10008.1.2.4.51')
      AND ( "ImageType" IS NULL OR NOT ("ImageType"::STRING ILIKE '%LOCALIZER%') )
      AND "SeriesInstanceUID" IS NOT NULL
      AND ("ImagePositionPatient"[2]) IS NOT NULL
),
ct_with_dz AS (    /* 2.  compute slice-spacing (dz) within each series               */
    SELECT
        ci.*,
        ROUND( ci.z_pos
             - LAG(ci.z_pos) OVER (PARTITION BY ci."SeriesInstanceUID" ORDER BY ci.z_pos)
             , 5)                                         AS dz
    FROM ct_instances ci
),
series_qc AS (     /* 3.  aggregate and derive quality metrics per series            */
    SELECT
        "SeriesInstanceUID",
        MIN("SeriesNumber")                      AS series_number,
        MIN("PatientID")                         AS patient_id,
        SUM("instance_size")                     AS total_bytes,
        COUNT(*)                                 AS n_images,
        COUNT(DISTINCT img_rows)                 AS n_rows_vals,
        COUNT(DISTINCT img_cols)                 AS n_cols_vals,
        COUNT(DISTINCT pix_sp_str)               AS n_pixsp_vals,
        COUNT(DISTINCT iop)                      AS n_iop_vals,
        COUNT(DISTINCT tube_current)             AS n_tube_vals,
        COUNT(DISTINCT z_pos)                    AS n_z_vals,
        COUNT(DISTINCT dz)                       AS n_dz_vals,   /* NULLs ignored */
        MIN(r1) AS r1,
        MIN(r2) AS r2,
        MIN(c1) AS c1,
        MIN(c2) AS c2
    FROM ct_with_dz
    GROUP BY "SeriesInstanceUID"
),
series_filtered AS ( /* 4. apply required consistency filters                         */
    SELECT *
    FROM   series_qc
    WHERE  n_rows_vals   = 1
       AND n_cols_vals   = 1
       AND n_pixsp_vals  = 1
       AND n_iop_vals    = 1
       AND n_tube_vals  <= 1                 /* allow all NULL or single value */
       AND (n_dz_vals = 0 OR n_dz_vals = 1)  /* uniform slice interval if available */
       AND n_images      = n_z_vals          /* one image per unique z position */
       AND ABS( ABS(r1 * c2 - r2 * c1) ) BETWEEN 0.90 AND 1.10   /* near-orthogonal */
)
SELECT
    "SeriesInstanceUID",
    series_number          AS "SeriesNumber",
    patient_id             AS "PatientID",
    ROUND(total_bytes / 1048576.0 , 2)  AS "SeriesSize_MiB"
FROM   series_filtered
ORDER BY total_bytes DESC
LIMIT 5;