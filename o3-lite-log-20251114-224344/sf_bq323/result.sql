SELECT
    ROUND(AVG(CAST("RepetitionTime" AS DOUBLE)), 4)      AS "avg_repetition_time",
    ROUND(AVG(CAST("EchoTime"       AS DOUBLE)), 4)      AS "avg_echo_time",
    ROUND(AVG(CAST("SliceThickness" AS DOUBLE)), 4)      AS "avg_slice_thickness",
    ROUND(
        COALESCE(AVG(CAST("RepetitionTime" AS DOUBLE)),0) +
        COALESCE(AVG(CAST("EchoTime"       AS DOUBLE)),0) +
        COALESCE(AVG(CAST("SliceThickness" AS DOUBLE)),0)
    , 4)                                                 AS "combined_overall_average"
FROM
    IDC.IDC_V17.DICOM_ALL
WHERE
      LOWER("collection_id") = 'prostatex'
  AND "Modality" = 'MR'
  AND (
        LOWER(COALESCE("SeriesDescription", '')) LIKE '%t2_tse_tra%'   -- label: t2w_prostateX
     OR LOWER(COALESCE("SeriesDescription", '')) LIKE '%adc%'          -- label: adc_prostateX
  );