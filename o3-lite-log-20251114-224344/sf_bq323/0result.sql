WITH filtered_sequences AS (
    SELECT
        CASE
            WHEN UPPER("SeriesDescription") LIKE '%T2_TSE_TRA%' THEN 't2w_prostateX'
            WHEN UPPER("SeriesDescription") LIKE '%ADC%'        THEN 'adc_prostateX'
        END                                              AS sequence_label,
        TRY_TO_DOUBLE("RepetitionTime")                  AS repetition_time,
        TRY_TO_DOUBLE("EchoTime")                        AS echo_time,
        TRY_TO_DOUBLE("SliceThickness")                  AS slice_thickness
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "collection_id" = 'prostatex' 
      AND "Modality" = 'MR'
      AND (
            UPPER("SeriesDescription") LIKE '%T2_TSE_TRA%' 
         OR UPPER("SeriesDescription") LIKE '%ADC%'
          )
)
SELECT
    ROUND(AVG(repetition_time), 4)      AS "avg_Repetition_Time",
    ROUND(AVG(echo_time), 4)            AS "avg_Echo_Time",
    ROUND(AVG(slice_thickness), 4)      AS "avg_Slice_Thickness",
    ROUND(
        NVL(AVG(repetition_time),0) + 
        NVL(AVG(echo_time),0) + 
        NVL(AVG(slice_thickness),0), 4
    )                                   AS "combined_overall_average"
FROM filtered_sequences
WHERE sequence_label IN ('t2w_prostateX', 'adc_prostateX');