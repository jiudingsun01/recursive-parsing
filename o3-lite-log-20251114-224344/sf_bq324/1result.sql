SELECT
    SUM(TO_NUMBER(dm."NumberOfFrames")) AS total_frames
FROM
    IDC.IDC_V17."DICOM_METADATA"   dm
JOIN
    IDC.IDC_V17."AUXILIARY_METADATA" am
      ON dm."SOPInstanceUID" = am."SOPInstanceUID"
WHERE
      am."collection_id" = 'tcga_brca'          -- TCGA-BRCA collection
  AND dm."Modality" = 'SM'                      -- whole-slide microscopy images
  AND LOWER(TO_VARCHAR(dm."SpecimenDescriptionSequence")) LIKE '%eosin%' ;