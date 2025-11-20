WITH filtered AS (      /* 1. keep only per–instance rows that pass basic criteria */
    SELECT
        "SeriesInstanceUID",
        "PatientID",
        "SeriesNumber",
        "instance_size",

        /* direction-cosine components */
        CAST(("ImageOrientationPatient"[0])::STRING AS FLOAT) AS row_x,
        CAST(("ImageOrientationPatient"[1])::STRING AS FLOAT) AS row_y,
        CAST(("ImageOrientationPatient"[3])::STRING AS FLOAT) AS col_x,
        CAST(("ImageOrientationPatient"[4])::STRING AS FLOAT) AS col_y,
        TO_VARCHAR("ImageOrientationPatient")                 AS iop_str,

        /* pixel spacing (stringified for comparison) */
        TO_VARCHAR("PixelSpacing")                            AS ps_str,

        /* pixel matrix size */
        "Rows",
        "Columns",

        /* exposure proxy */
        "XRayTubeCurrentInmA",

        /* image position */
        CAST(("ImagePositionPatient"[0])::STRING AS FLOAT)    AS ipp_x,
        CAST(("ImagePositionPatient"[1])::STRING AS FLOAT)    AS ipp_y,
        CAST(("ImagePositionPatient"[2])::STRING AS FLOAT)    AS ipp_z
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "Modality" = 'CT'
      AND "collection_id" <> 'nlst'                                   -- exclude NLST
      AND ( "ImageType" IS NULL OR NOT ILIKE(TO_VARCHAR("ImageType"), '%LOCALIZER%') )
      AND "TransferSyntaxUID" NOT IN ('1.2.840.10008.1.2.4.70',
                                      '1.2.840.10008.1.2.4.51')       -- no JPEG-compressed
),
with_iop AS (          /* 2. compute cross-product z-component & xy position key */
    SELECT
        f.*,
        ABS(f.row_x * f.col_y - f.row_y * f.col_x)                    AS iop_z,
        CONCAT(TO_VARCHAR(f.ipp_x), ',', TO_VARCHAR(f.ipp_y))          AS xy_pos
    FROM filtered f
    WHERE row_x IS NOT NULL AND row_y IS NOT NULL
      AND col_x IS NOT NULL AND col_y IS NOT NULL
      AND ipp_z IS NOT NULL
),
z_diffs AS (          /* 3. per-slice Δz */
    SELECT
        w.*,
        ROUND(
            ABS(w.ipp_z - LAG(w.ipp_z) OVER (PARTITION BY w."SeriesInstanceUID"
                                              ORDER BY w.ipp_z)
            ), 5)                                                    AS dz
    FROM with_iop w
),
series_level AS (      /* 4. aggregate per series */
    SELECT
        "SeriesInstanceUID",
        MAX("PatientID")                        AS "PatientID",
        MAX("SeriesNumber")                     AS "SeriesNumber",
        SUM("instance_size") / 1048576.0        AS series_size_mib,
        COUNT(*)                                AS num_images,
        COUNT(DISTINCT ipp_z)                   AS z_cnt,
        COUNT(DISTINCT dz)                      AS dz_cnt,
        COUNT(DISTINCT iop_str)                 AS iop_cnt,
        MIN(iop_z)                              AS iop_z_min,
        MAX(iop_z)                              AS iop_z_max,
        COUNT(DISTINCT ps_str)                  AS ps_cnt,
        COUNT(DISTINCT "Rows")                  AS rows_cnt,
        COUNT(DISTINCT "Columns")               AS cols_cnt,
        COUNT(DISTINCT "XRayTubeCurrentInmA")   AS exp_cnt,
        COUNT(DISTINCT xy_pos)                  AS xy_cnt
    FROM z_diffs
    GROUP BY "SeriesInstanceUID"
),
valid_series AS (      /* 5. enforce consistency requirements */
    SELECT *
    FROM series_level
    WHERE num_images = z_cnt                 -- no duplicate z positions
      AND (dz_cnt = 1 OR dz_cnt = 0)         -- constant slice interval
      AND iop_cnt = 1                        -- single orientation
      AND iop_z_min BETWEEN 0.99 AND 1.01    -- axial orientation check
      AND iop_z_max BETWEEN 0.99 AND 1.01
      AND ps_cnt = 1                         -- constant pixel spacing
      AND rows_cnt = 1                       -- constant rows
      AND cols_cnt = 1                       -- constant columns
      AND exp_cnt <= 1                       -- constant exposure (if present)
      AND xy_cnt = 1                         -- constant xy origin
)
/* 6. top five heaviest CT series */
SELECT
    "SeriesInstanceUID",
    "SeriesNumber",
    "PatientID",
    ROUND(series_size_mib, 2) AS series_size_mib
FROM valid_series
ORDER BY series_size_mib DESC
LIMIT 5;