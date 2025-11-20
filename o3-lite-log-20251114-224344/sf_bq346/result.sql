WITH seg AS (
    SELECT
        s."SegmentedPropertyCategory":"CodeMeaning"::string AS category
    FROM   IDC.IDC_V17."SEGMENTATIONS"           AS s
    JOIN   IDC.IDC_V17."DICOM_ALL"               AS d
           ON s."SOPInstanceUID" = d."SOPInstanceUID"
    WHERE  d."Modality"    = 'SEG'
      AND  d."SOPClassUID" = '1.2.840.10008.5.1.4.1.1.66.4'
      AND  d."access"      = 'Public'
)
SELECT
    category AS "SegmentedPropertyCategory_CodeMeaning",
    COUNT(*) AS "SegmentationCount"
FROM   seg
WHERE  category IS NOT NULL
GROUP BY category
ORDER BY "SegmentationCount" DESC
LIMIT 5;