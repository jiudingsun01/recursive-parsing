WITH
/* 1. SOPInstanceUIDs that belong to the given MR series */
mr_instances AS (
    SELECT "SOPInstanceUID"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
),
/* 2. Segmentation series that reference (segment) the given MR series */
seg_series AS (
    SELECT DISTINCT "SeriesInstanceUID"
    FROM IDC.IDC_V17.SEGMENTATIONS
    WHERE "segmented_SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
),
/* 3. SOPInstanceUIDs from those segmentation series */
seg_instances AS (
    SELECT "SOPInstanceUID"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "SeriesInstanceUID" IN (SELECT "SeriesInstanceUID" FROM seg_series)
),
/* 4. Union of MR and associated segmentation instances */
all_relevant_instances AS (
    SELECT * FROM mr_instances
    UNION ALL
    SELECT * FROM seg_instances
)
/* 5. Count SOP instances per Modality and return the modality with the highest count */
SELECT
    d."Modality",
    COUNT(DISTINCT a."SOPInstanceUID") AS "Total_SOPInstances"
FROM all_relevant_instances a
JOIN IDC.IDC_V17.DICOM_ALL d
  ON d."SOPInstanceUID" = a."SOPInstanceUID"
GROUP BY d."Modality"
ORDER BY "Total_SOPInstances" DESC
LIMIT 1;