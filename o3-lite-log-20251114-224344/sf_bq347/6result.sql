WITH seg_series AS (
    /* All segmentation series that reference the specified MR series */
    SELECT DISTINCT "SeriesInstanceUID"
    FROM IDC.IDC_V17.SEGMENTATIONS
    WHERE "segmented_SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
),
all_instances AS (
    /* MR series instances */
    SELECT 
        "Modality",
        "SOPInstanceUID"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
    
    UNION ALL
    
    /* Segmentation instances associated with that MR series */
    SELECT 
        d."Modality",
        d."SOPInstanceUID"
    FROM IDC.IDC_V17.DICOM_ALL d
    JOIN seg_series s
      ON d."SeriesInstanceUID" = s."SeriesInstanceUID"
)
SELECT 
    "Modality",
    COUNT(*) AS "SOPInstanceCount"
FROM all_instances
GROUP BY "Modality"
ORDER BY "SOPInstanceCount" DESC
LIMIT 1;