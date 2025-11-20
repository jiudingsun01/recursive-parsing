WITH filtered_instances AS (
  SELECT DISTINCT 
         d."SOPInstanceUID",
         TRY_TO_NUMBER(d."NumberOfFrames") AS frames
  FROM IDC.IDC_V17."DICOM_ALL" AS d,
       LATERAL FLATTEN(input => d."SpecimenDescriptionSequence")         sd,
       LATERAL FLATTEN(input => sd.value:"SpecimenPreparationSequence")  sp,
       LATERAL FLATTEN(input => sp.value:"SpecimenPreparationStepContentItemSequence") spc
  WHERE d."collection_id" = 'tcga_brca'           -- TCGA-BRCA collection
    AND d."Modality" = 'SM'                       -- whole-slide microscopy images
    AND LOWER(spc.value::string) LIKE '%eosin%'   -- eosin staining step present
)
SELECT SUM(frames) AS total_frames
FROM filtered_instances;