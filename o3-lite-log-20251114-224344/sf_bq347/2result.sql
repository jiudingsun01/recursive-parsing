WITH primary_mr AS (
    -- SOP instances that belong to the specified MR series
    SELECT "SOPInstanceUID"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
),
seg_instances AS (
    -- SOP instances of segmentation objects that reference the specified MR series
    SELECT "SOPInstanceUID"
    FROM IDC.IDC_V17.SEGMENTATIONS
    WHERE "segmented_SeriesInstanceUID" = '1.3.6.1.4.1.14519.5.2.1.3671.4754.105976129314091491952445656147'
),
union_sops AS (
    -- Union of MR series instances and associated segmentation instances
    SELECT * FROM primary_mr
    UNION        -- eliminates any possible duplicates
    SELECT * FROM seg_instances
),
modality_counts AS (
    -- Determine modality for each SOPInstanceUID and count per modality
    SELECT d."Modality",
           COUNT(*) AS sop_count
    FROM IDC.IDC_V17.DICOM_ALL d
    JOIN union_sops u
      ON d."SOPInstanceUID" = u."SOPInstanceUID"
    GROUP BY d."Modality"
)
-- Return modality with the greatest number of SOP instances
SELECT "Modality",
       sop_count
FROM modality_counts
ORDER BY sop_count DESC
LIMIT 1;