SELECT
    SUM(COALESCE(TRY_TO_NUMBER("NumberOfFrames"),0)) AS "total_frames"
FROM
    IDC.IDC_V17.DICOM_ALL
WHERE
    "collection_name" = 'TCGA-BRCA'                                  -- TCGA-BRCA collection
    AND "Modality" = 'SM'                                            -- whole-slide microscopy images
    AND "SOPClassUID" = '1.2.840.10008.5.1.4.1.1.77.1.6'             -- VL Whole-Slide Microscopy Image
    AND LOWER("SpecimenDescriptionSequence") LIKE '%eosin%'          -- eosin mentioned in preparation
;