WITH seg_series AS (
    /* 1) segmentation series that reference the specified MR series */
    SELECT DISTINCT "SeriesInstanceUID"
    FROM IDC.IDC_V17."SEGMENTATIONS"
    WHERE "segmented_SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
), all_relevant_series AS (
    /* 2) union of the original MR series and its associated segmentation series */
    SELECT '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147' AS "SeriesInstanceUID"
    UNION
    SELECT "SeriesInstanceUID" FROM seg_series
), instances_union AS (
    /* 3) all SOP instances belonging to the series in our union */
    SELECT 
        "Modality",
        "SOPInstanceUID"
    FROM IDC.IDC_V17."DICOM_ALL"
    WHERE "SeriesInstanceUID" IN (SELECT "SeriesInstanceUID" FROM all_relevant_series)
)
SELECT 
    "Modality",
    COUNT(DISTINCT "SOPInstanceUID") AS "Total_SOP_Instances"
FROM instances_union
GROUP BY "Modality"
ORDER BY "Total_SOP_Instances" DESC
LIMIT 1;