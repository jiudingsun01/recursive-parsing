SELECT
    SUM(TRY_TO_NUMBER("NumberOfFrames")) AS total_frames
FROM
    IDC.IDC_V17.DICOM_ALL
WHERE
    LOWER("collection_id") = 'tcga_brca'                 -- TCGA-BRCA collection
    AND "Modality" = 'SM'                                -- Whole-slide microscopy modality
    AND "SpecimenDescriptionSequence" IS NOT NULL        -- Has specimen preparation details
    AND LOWER("SpecimenDescriptionSequence"::STRING) LIKE '%eosin%'  -- Contains eosin staining step
;