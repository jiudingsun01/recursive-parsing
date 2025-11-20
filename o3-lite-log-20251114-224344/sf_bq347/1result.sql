WITH
-- All SOP instances that belong to the specified MR series
orig_inst AS (
    SELECT 
        "SOPInstanceUID",
        "Modality"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
),
-- Segmentation SOPInstanceUIDs that reference the specified series
seg_uid AS (
    -- From SEGMENTATIONS table
    SELECT DISTINCT "SOPInstanceUID"
    FROM IDC.IDC_V17.SEGMENTATIONS
    WHERE "segmented_SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
    
    UNION
    
    -- From QUANTITATIVE_MEASUREMENTS table
    SELECT DISTINCT "segmentationInstanceUID" AS "SOPInstanceUID"
    FROM IDC.IDC_V17.QUANTITATIVE_MEASUREMENTS
    WHERE "sourceSegmentedSeriesUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
),
-- Full metadata for those segmentation instances
seg_inst AS (
    SELECT 
        d."SOPInstanceUID",
        d."Modality"
    FROM IDC.IDC_V17.DICOM_ALL d
    WHERE d."SOPInstanceUID" IN (SELECT "SOPInstanceUID" FROM seg_uid)
),
-- Combine original MR instances with associated segmentation instances
union_set AS (
    SELECT * FROM orig_inst
    UNION ALL
    SELECT * FROM seg_inst
)
-- Determine modality with the greatest number of SOP instances
SELECT 
    "Modality",
    COUNT(DISTINCT "SOPInstanceUID") AS "SOPInstanceCount"
FROM union_set
GROUP BY "Modality"
ORDER BY "SOPInstanceCount" DESC
LIMIT 1;