WITH
-- 1.  All SOP instances that belong to the specified MR series
mr_series_instances AS (
    SELECT
        "SOPInstanceUID",
        "Modality"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
),

-- 2.  SOPInstanceUIDs of segmentation objects that reference the MR series
segmentation_sop_uids AS (
    SELECT DISTINCT
        "SOPInstanceUID"
    FROM IDC.IDC_V17.SEGMENTATIONS
    WHERE "segmented_SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
),

-- 3.  Retrieve those segmentation instances (with their modality) from DICOM_ALL
segmentation_instances AS (
    SELECT
        da."SOPInstanceUID",
        da."Modality"
    FROM IDC.IDC_V17.DICOM_ALL da
    JOIN segmentation_sop_uids su
      ON da."SOPInstanceUID" = su."SOPInstanceUID"
),

-- 4.  Union MR series instances with their associated segmentation instances
all_relevant_instances AS (
    SELECT * FROM mr_series_instances
    UNION ALL
    SELECT * FROM segmentation_instances
)

-- 5.  Count SOP instances per modality and return the modality with the highest count
SELECT
    "Modality",
    COUNT(*) AS sop_instance_count
FROM all_relevant_instances
GROUP BY "Modality"
ORDER BY sop_instance_count DESC
LIMIT 1;