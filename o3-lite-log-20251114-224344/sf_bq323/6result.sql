WITH instance_filtered AS (   /* 1. keep only MR sequences of interest and cast numeric values */
    SELECT
        "SeriesInstanceUID",
        CASE
            WHEN LOWER("SeriesDescription") LIKE '%t2_tse_tra%' THEN 't2w_prostateX'
            WHEN UPPER("SeriesDescription") LIKE '%ADC%'        THEN 'adc_prostateX'
        END                                               AS sequence_label,
        TRY_TO_DOUBLE("RepetitionTime")                   AS repetition_time,
        TRY_TO_DOUBLE("EchoTime")                         AS echo_time,
        TRY_TO_DOUBLE("SliceThickness")                   AS slice_thickness
    FROM   IDC.IDC_V17.DICOM_ALL
    WHERE  LOWER("collection_id") = 'prostatex'
      AND  "Modality" = 'MR'
      AND  (
              LOWER("SeriesDescription") LIKE '%t2_tse_tra%'
           OR UPPER("SeriesDescription") LIKE '%ADC%'
           )
      /* ensure numeric values exist after casting */
      AND  TRY_TO_DOUBLE("RepetitionTime")  IS NOT NULL
      AND  TRY_TO_DOUBLE("EchoTime")        IS NOT NULL
      AND  TRY_TO_DOUBLE("SliceThickness")  IS NOT NULL
),
series_level AS (          /* 2. aggregate to one value per series */
    SELECT
        "SeriesInstanceUID",
        sequence_label,
        AVG(repetition_time)  AS avg_repetition_time,
        AVG(echo_time)        AS avg_echo_time,
        AVG(slice_thickness)  AS avg_slice_thickness
    FROM   instance_filtered
    GROUP  BY "SeriesInstanceUID", sequence_label
),
overall_avgs AS (          /* 3. overall averages across all labelled series */
    SELECT
        AVG(avg_repetition_time) AS overall_avg_repetition_time,
        AVG(avg_echo_time)       AS overall_avg_echo_time,
        AVG(avg_slice_thickness) AS overall_avg_slice_thickness
    FROM   series_level
)
SELECT
    ROUND(overall_avg_repetition_time, 4)                            AS average_repetition_time,
    ROUND(overall_avg_echo_time,       4)                            AS average_echo_time,
    ROUND(overall_avg_slice_thickness, 4)                            AS average_slice_thickness,
    ROUND(
        overall_avg_repetition_time + 
        overall_avg_echo_time + 
        overall_avg_slice_thickness, 4)                              AS combined_overall_average
FROM   overall_avgs;