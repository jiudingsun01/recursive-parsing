SELECT
    SUM(TRY_TO_NUMBER("NumberOfFrames")) AS total_frames
FROM
    IDC.IDC_V17.DICOM_ALL
WHERE
    LOWER("Modality") = 'sm'                                   -- whole-slide microscopy images
    AND LOWER("collection_id") = 'tcga_brca'                   -- TCGA-BRCA collection
    AND "NumberOfFrames" IS NOT NULL                           -- ensure frame count exists
    AND LOWER(TO_VARCHAR("SpecimenDescriptionSequence")) LIKE '%eosin%'  -- eosin staining step
;