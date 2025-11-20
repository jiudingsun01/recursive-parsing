SELECT
    SUM(TRY_TO_NUMBER("NumberOfFrames")) AS total_frames
FROM
    IDC.IDC_V17.DICOM_ALL
WHERE
    LOWER("collection_id") = 'tcga_brca'        -- TCGA-BRCA collection
    AND "Modality" = 'SM'                       -- Whole-slide microscopy modality
    AND "NumberOfFrames" IS NOT NULL            -- Ensure frame count exists
    AND "SpecimenDescriptionSequence" IS NOT NULL
    AND LOWER(TO_VARCHAR("SpecimenDescriptionSequence")) LIKE '%eosin%';  -- Eosin staining step