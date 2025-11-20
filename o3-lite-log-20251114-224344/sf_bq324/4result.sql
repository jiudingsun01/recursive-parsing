SELECT
    SUM(TRY_CAST("NumberOfFrames" AS NUMBER)) AS total_frames
FROM
    "IDC"."IDC_V17"."DICOM_ALL"
WHERE
    "collection_id" = 'tcga_brca'         -- TCGA-BRCA collection
    AND "Modality" = 'SM'                 -- Whole-slide microscopy images
    AND LOWER("SpecimenDescriptionSequence"::STRING) LIKE '%eosin%'  -- contains eosin staining step
;