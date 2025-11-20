SELECT
    s."SegmentedPropertyCategory":"CodeMeaning"::STRING     AS "SegmentedPropertyCategory_CodeMeaning",
    COUNT(*)                                                AS "Segmentation_Count"
FROM
    IDC.IDC_V17.SEGMENTATIONS          AS s
JOIN
    IDC.IDC_V17.DICOM_ALL              AS d
      ON s."SOPInstanceUID" = d."SOPInstanceUID"
WHERE
        d."access"      = 'Public'
    AND d."Modality"    = 'SEG'
    AND d."SOPClassUID" = '1.2.840.10008.5.1.4.1.1.66.4'
    AND s."segmented_SeriesInstanceUID" IS NOT NULL     -- ensure original instance is referenced
GROUP BY
    "SegmentedPropertyCategory_CodeMeaning"
ORDER BY
    "Segmentation_Count" DESC
LIMIT 5;