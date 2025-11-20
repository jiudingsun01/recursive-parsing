WITH seq_values AS (
    SELECT
        "SeriesInstanceUID",
        CASE
            WHEN LOWER("SeriesDescription") LIKE '%t2_tse_tra%' THEN 't2w_prostateX'
            WHEN UPPER("SeriesDescription") LIKE '%ADC%'          THEN 'adc_prostateX'
        END                                                   AS seq_label,
        MIN(TRY_TO_NUMBER("RepetitionTime"))                  AS repetition_time,
        MIN(TRY_TO_NUMBER("EchoTime"))                        AS echo_time,
        MIN(TRY_TO_NUMBER("SliceThickness"))                  AS slice_thickness
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "collection_id" = 'prostatex'
      AND "Modality" = 'MR'
      AND (
            LOWER("SeriesDescription") LIKE '%t2_tse_tra%'
         OR UPPER("SeriesDescription") LIKE '%ADC%'
      )
    GROUP BY
        "SeriesInstanceUID",
        seq_label
),
averages AS (
    SELECT
        ROUND(AVG(repetition_time), 4)    AS average_repetition_time,
        ROUND(AVG(echo_time), 4)          AS average_echo_time,
        ROUND(AVG(slice_thickness), 4)    AS average_slice_thickness
    FROM seq_values
)
SELECT
    average_repetition_time,
    average_echo_time,
    average_slice_thickness,
    ROUND(
        average_repetition_time + average_echo_time + average_slice_thickness,
        4
    ) AS combined_overall_average
FROM averages;