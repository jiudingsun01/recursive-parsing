WITH mr_instances AS (
    -- SOP instances from the specified MR series
    SELECT 
        "SOPInstanceUID",
        "Modality"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
), 
seg_sops AS (
    -- SOPInstanceUIDs of segmentation objects that reference the MR series
    SELECT 
        "SOPInstanceUID"
    FROM IDC.IDC_V17.SEGMENTATIONS
    WHERE "segmented_SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
), 
seg_instances AS (
    -- Retrieve modality for those segmentation SOPs
    SELECT 
        d."SOPInstanceUID",
        d."Modality"
    FROM IDC.IDC_V17.DICOM_ALL d
    INNER JOIN seg_sops s
        ON d."SOPInstanceUID" = s."SOPInstanceUID"
), 
all_instances AS (
    -- Union MR series instances with associated segmentation instances
    SELECT * FROM mr_instances
    UNION ALL
    SELECT * FROM seg_instances
)
-- Count SOP instances per modality and return the modality with the highest count
SELECT 
    "Modality",
    COUNT(*) AS "SOPInstanceCount"
FROM all_instances
GROUP BY "Modality"
ORDER BY "SOPInstanceCount" DESC
LIMIT 1;