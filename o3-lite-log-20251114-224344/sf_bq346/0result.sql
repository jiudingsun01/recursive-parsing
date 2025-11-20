SELECT
    seg."SegmentedPropertyCategory":"CodeMeaning"::STRING AS "SegmentedPropertyCategory_CodeMeaning",
    COUNT(*) AS "SegmentationCount"
FROM
    "IDC"."IDC_V17"."SEGMENTATIONS" AS seg
JOIN
    "IDC"."IDC_V17"."DICOM_ALL" AS d
    ON seg."SOPInstanceUID" = d."SOPInstanceUID"
WHERE
    d."Modality"      = 'SEG'
    AND d."SOPClassUID" = '1.2.840.10008.5.1.4.1.1.66.4'
    AND d."access"     = 'Public'
    AND seg."SegmentedPropertyCategory" IS NOT NULL
GROUP BY
    "SegmentedPropertyCategory_CodeMeaning"
ORDER BY
    "SegmentationCount" DESC
LIMIT 5;