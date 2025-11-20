/* -----------------------------------------------------------------
   CT series that
     • are NOT from the “NLST” collection
     • use neither of the two JPEG transfer syntaxes
     • contain no LOCALIZER images
     • have a single ImageOrientationPatient, single PixelSpacing,
       single Rows / Columns, identical first two IPP coordinates,
       #instances = #distinct IPPs, |dot-product|≈1 (±0.01)
   and, for each qualified series, return the requested QA metrics
   ordered by slice-interval tolerance, exposure-range and UID.
-------------------------------------------------------------------*/
WITH base AS (      -- 1. pre–filter rows that can never qualify
    SELECT
        "SeriesInstanceUID"                            AS series_uid ,
        "SeriesNumber"                                 AS series_number ,
        "StudyInstanceUID"                             AS study_uid ,
        "PatientID"                                    AS patient_id ,
        "SOPInstanceUID"                               AS sop_uid ,
        "instance_size"                                AS inst_size ,
        "Rows" ,
        "Columns" ,
        "SliceThickness" ,
        "ImageOrientationPatient"                      AS iop_var ,
        "PixelSpacing"                                 AS ps_var ,
        "ImageType"                                    AS itype_var ,
        "ImagePositionPatient"                         AS ipp_var ,
        "Exposure" ,
        "TransferSyntaxUID"
    FROM  "IDC"."IDC_V17"."DICOM_ALL"
    WHERE "Modality" = 'CT'
      AND ( "collection_name" IS NULL  OR "collection_name" <> 'NLST')
      AND "TransferSyntaxUID" NOT IN ('1.2.840.10008.1.2.4.70',
                                      '1.2.840.10008.1.2.4.51')
),
per_instance AS (   -- 2. unpack VARIANTs, derive helpful scalars
    SELECT
        series_uid ,            series_number , study_uid , patient_id ,
        sop_uid , inst_size , "Rows" , "Columns" , "SliceThickness" ,
        TO_VARCHAR(iop_var)     AS iop_str ,
        TO_VARCHAR(ps_var)      AS ps_str ,
        TO_VARCHAR(itype_var)   AS itype_str ,
        TO_VARCHAR(ipp_var)     AS ipp_str ,
        (iop_var[0]::FLOAT)     AS u1 ,
        (iop_var[1]::FLOAT)     AS u2 ,
        (iop_var[2]::FLOAT)     AS u3 ,
        (iop_var[3]::FLOAT)     AS v1 ,
        (iop_var[4]::FLOAT)     AS v2 ,
        (iop_var[5]::FLOAT)     AS v3 ,
        (ipp_var[0]::FLOAT)     AS x ,
        (ipp_var[1]::FLOAT)     AS y ,
        (ipp_var[2]::FLOAT)     AS z ,
        TRY_TO_DOUBLE("Exposure") AS exposure_val
    FROM base
),
geom AS (           -- 3. per-instance geometry / dot-product
    SELECT  *,
        (u1*v2 - u2*v1)                              AS cross_z,
        CONCAT(TO_VARCHAR(x),',',TO_VARCHAR(y))      AS xy_key
    FROM    per_instance
),
slice_diff AS (     -- 4. z–spacing per series (Δz)
    SELECT
        series_uid ,
        ABS( z - LAG(z) OVER (PARTITION BY series_uid ORDER BY z) ) AS dz
    FROM   geom
),
slice_stats AS (    -- 5. min / max Δz for every series
    SELECT series_uid ,
           MAX(dz) AS max_dz ,
           MIN(dz) AS min_dz
    FROM   slice_diff
    WHERE  dz IS NOT NULL
    GROUP  BY series_uid
),
series_agg AS (     -- 6. aggregate everything needed per series
    SELECT
        series_uid ,
        MAX(series_number)                               AS series_number ,
        MAX(study_uid)                                   AS study_uid ,
        MAX(patient_id)                                  AS patient_id ,
        COUNT(*)                                         AS num_instances ,
        COUNT(DISTINCT iop_str)                          AS n_iop ,
        COUNT(DISTINCT ps_str)                           AS n_ps ,
        COUNT(DISTINCT "Rows")                           AS n_rows ,
        COUNT(DISTINCT "Columns")                        AS n_cols ,
        COUNT(DISTINCT "SliceThickness")                 AS n_thick ,
        COUNT(DISTINCT ipp_str)                          AS n_ipp ,
        COUNT(DISTINCT xy_key)                           AS n_xy ,
        MAX(ABS(ABS(cross_z) - 1))                       AS max_dot_dev ,
        MAX(ABS(cross_z))                                AS max_dot ,
        MAX(CASE WHEN UPPER(itype_str) LIKE '%LOCALIZER%' THEN 1 ELSE 0 END)
                                                          AS has_localizer ,
        SUM(inst_size)                                   AS total_bytes ,
        COUNT(DISTINCT exposure_val)                     AS n_exposure ,
        MAX(exposure_val)                                AS max_exposure ,
        MIN(exposure_val)                                AS min_exposure
    FROM   geom
    GROUP  BY series_uid
),
qualified AS (      -- 7. keep only series passing every QA rule
    SELECT  a.* ,
            s.max_dz , s.min_dz
    FROM    series_agg a
    JOIN    slice_stats s  ON a.series_uid = s.series_uid
    WHERE   n_iop       = 1
        AND n_ps        = 1
        AND n_rows      = 1
        AND n_cols      = 1
        AND has_localizer = 0
        AND max_dot_dev <= 0.01
        AND num_instances = n_ipp
        AND n_xy         = 1
)
-- 8. final report -------------------------------------------------
SELECT
    series_uid                                  AS "SeriesInstanceUID" ,
    series_number                               AS "SeriesNumber" ,
    study_uid                                   AS "StudyInstanceUID" ,
    patient_id                                  AS "PatientID" ,
    ROUND(max_dot           ,4)                 AS "MaxDotProduct" ,
    num_instances                               AS "NumInstances" ,
    n_thick                                     AS "DistinctSliceThicknessValues" ,
    ROUND(max_dz            ,4)                 AS "MaxSliceIntervalDiff" ,
    ROUND(min_dz            ,4)                 AS "MinSliceIntervalDiff" ,
    ROUND(max_dz - min_dz   ,4)                 AS "SliceIntervalTolerance" ,
    n_exposure                                  AS "DistinctExposureValues" ,
    ROUND(max_exposure       ,4)                AS "MaxExposure" ,
    ROUND(min_exposure       ,4)                AS "MinExposure" ,
    ROUND(COALESCE(max_exposure ,0) - COALESCE(min_exposure ,0) ,4)
                                                AS "ExposureRange" ,
    ROUND(total_bytes / (1024*1024) ,4)         AS "SeriesSizeMiB"
FROM   qualified
ORDER  BY
        "SliceIntervalTolerance" DESC ,
        "ExposureRange"          DESC ,
        "SeriesInstanceUID"      DESC;