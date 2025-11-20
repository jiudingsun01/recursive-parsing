WITH per_slice AS (   /* 1. retain CT instances that satisfy per-image constraints */
    SELECT
        "SeriesInstanceUID",
        "SeriesNumber",
        "PatientID",
        "instance_size",
        TO_VARCHAR("ImageType")                    AS image_type_str,
        "TransferSyntaxUID",
        "KVP",
        TO_VARCHAR("PixelSpacing")                AS pixel_spacing_str,
        "Rows",
        "Columns",
        "ImagePositionPatient",
        "ImageOrientationPatient",
        ("ImagePositionPatient"[2])::FLOAT        AS zpos               -- z-coordinate
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "Modality" = 'CT'
      AND "collection_id" <> 'nlst'                                      -- exclude NLST
      AND "TransferSyntaxUID" NOT IN ('1.2.840.10008.1.2.4.70',
                                      '1.2.840.10008.1.2.4.51')          -- exclude JPEG compressed
      AND ("ImageType" IS NULL
           OR NOT REGEXP_LIKE(UPPER(TO_VARCHAR("ImageType")), 'LOCALIZER')) -- exclude LOCALIZER
      AND "ImagePositionPatient" IS NOT NULL
      AND "ImageOrientationPatient" IS NOT NULL
      AND ARRAY_SIZE("ImageOrientationPatient") = 6                      -- need 6 direction cosines
),                                                                       
slice_diffs AS (  /* 2. compute slice spacing */
    SELECT
        ps.*,
        LAG(zpos) OVER (PARTITION BY "SeriesInstanceUID" ORDER BY zpos)              AS prev_z,
        ABS(zpos - LAG(zpos) OVER (PARTITION BY "SeriesInstanceUID" ORDER BY zpos))  AS dz
    FROM per_slice ps
),                                                                        
series_agg AS (  /* 3. aggregate per series and test consistency */
    SELECT
        "SeriesInstanceUID",
        MAX("SeriesNumber")                                   AS series_number,
        MAX("PatientID")                                      AS patient_id,
        SUM("instance_size") / 1048576.0                      AS series_size_mb,  -- bytes → MiB
        COUNT(*)                                              AS num_images,
        COUNT(DISTINCT CASE WHEN dz IS NOT NULL THEN dz END)  AS distinct_dz,
        COUNT(DISTINCT pixel_spacing_str)                     AS distinct_pixsp,
        COUNT(DISTINCT TO_VARCHAR("ImageOrientationPatient")) AS distinct_orient,
        COUNT(DISTINCT "Rows")                                AS distinct_rows,
        COUNT(DISTINCT "Columns")                             AS distinct_cols,
        COUNT(DISTINCT "KVP")                                 AS distinct_kvp,
        COUNT(DISTINCT zpos)                                  AS unique_z,
        AVG(("ImageOrientationPatient"[0])::FLOAT)            AS r1,
        AVG(("ImageOrientationPatient"[1])::FLOAT)            AS r2,
        AVG(("ImageOrientationPatient"[3])::FLOAT)            AS c1,
        AVG(("ImageOrientationPatient"[4])::FLOAT)            AS c2
    FROM slice_diffs
    GROUP BY "SeriesInstanceUID"
),                                                                        
filtered AS (  /* 4. apply series-level filters */
    SELECT *
    FROM series_agg
    WHERE distinct_dz  = 1     -- uniform slice spacing
      AND distinct_pixsp = 1   -- single pixel spacing
      AND distinct_orient = 1  -- single orientation
      AND distinct_rows = 1    -- constant rows
      AND distinct_cols = 1    -- constant cols
      AND distinct_kvp  = 1    -- constant exposure
      AND num_images = unique_z -- no duplicate slices
      AND ABS(r1 * c2 - r2 * c1) BETWEEN 0.99 AND 1.01  -- alignment with axial plane
)                                                                         
/* 5. return top 5 largest qualifying series */
SELECT
    "SeriesInstanceUID",
    series_number  AS "SeriesNumber",
    patient_id     AS "PatientID",
    ROUND(series_size_mb, 2) AS "SeriesSize_MiB"
FROM filtered
ORDER BY series_size_mb DESC
LIMIT 5;