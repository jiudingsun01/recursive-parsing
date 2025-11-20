WITH
-- 1.  All SOP instances in the specified MR series
mr_instances AS (
    SELECT 
        "SOPInstanceUID",
        "Modality"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
),
-- 2.  Segmentation series that reference the specified MR series
seg_series AS (
    SELECT DISTINCT 
        "SeriesInstanceUID"
    FROM IDC.IDC_V17.SEGMENTATIONS
    WHERE "segmented_SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
),
-- 3.  All SOP instances belonging to those segmentation series
seg_instances AS (
    SELECT 
        d."SOPInstanceUID",
        d."Modality"
    FROM IDC.IDC_V17.DICOM_ALL d
    JOIN seg_series s
      ON d."SeriesInstanceUID" = s."SeriesInstanceUID"
),
-- 4.  Union of MR and associated SEG instances
all_related_instances AS (
    SELECT * FROM mr_instances
    UNION ALL
    SELECT * FROM seg_instances
)
-- 5.  Count SOP instances per modality and find the modality with the maximum count
SELECT 
    "Modality",
    COUNT(DISTINCT "SOPInstanceUID") AS "SOPInstanceCount"
FROM all_related_instances
GROUP BY "Modality"
ORDER BY "SOPInstanceCount" DESC
LIMIT 1;