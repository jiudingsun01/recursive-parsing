WITH seq AS (
    /* 1.  Select MR instances from the prostatex collection and
           assign the required labels */
    SELECT
        CASE
            WHEN LOWER("SeriesDescription") LIKE '%t2_tse_tra%' THEN 't2w_prostateX'
            WHEN LOWER("SeriesDescription") LIKE '%adc%'        THEN 'adc_prostateX'
        END                                                   AS label,
        "SeriesInstanceUID",
        TRY_TO_DOUBLE("RepetitionTime")                       AS repetition_time,
        TRY_TO_DOUBLE("EchoTime")                             AS echo_time,
        TRY_TO_DOUBLE("SliceThickness")                       AS slice_thickness
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE LOWER("collection_id") = 'prostatex'
      AND "Modality" = 'MR'
      AND (
             LOWER("SeriesDescription") LIKE '%t2_tse_tra%'
          OR LOWER("SeriesDescription") LIKE '%adc%'
          )
),
/* 2.  Compute average parameters per sequence (SeriesInstanceUID) */
per_series AS (
    SELECT
        label,
        "SeriesInstanceUID",
        AVG(repetition_time)  AS avg_repetition_time,
        AVG(echo_time)        AS avg_echo_time,
        AVG(slice_thickness)  AS avg_slice_thickness
    FROM seq
    GROUP BY label, "SeriesInstanceUID"
),
/* 3.  Compute overall averages across all labelled sequences */
overall AS (
    SELECT
        AVG(avg_repetition_time) AS overall_avg_repetition_time,
        AVG(avg_echo_time)       AS overall_avg_echo_time,
        AVG(avg_slice_thickness) AS overall_avg_slice_thickness
    FROM per_series
)
/* 4.  Return the required averages and their combined sum */
SELECT
    ROUND(overall_avg_repetition_time, 4) AS "average_repetition_time",
    ROUND(overall_avg_echo_time,        4) AS "average_echo_time",
    ROUND(overall_avg_slice_thickness,  4) AS "average_slice_thickness",
    ROUND(
        overall_avg_repetition_time 
      + overall_avg_echo_time 
      + overall_avg_slice_thickness,    4) AS "combined_overall_average"
FROM overall;