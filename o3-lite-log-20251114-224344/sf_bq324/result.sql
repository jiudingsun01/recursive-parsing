SELECT
    SUM(TRY_TO_NUMBER("NumberOfFrames")) AS total_frames
FROM
    IDC.IDC_V17.DICOM_ALL
WHERE
    "Modality" = 'SM'                                       -- whole-slide microscopy images
    AND "collection_id" = 'tcga_brca'                       -- TCGA-BRCA collection
    AND "NumberOfFrames" IS NOT NULL                        -- only instances with frame count
    AND LOWER("SpecimenDescriptionSequence") LIKE '%eosin%' -- eosin staining step present
;