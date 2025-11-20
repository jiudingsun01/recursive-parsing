WITH "filtered_segmentations" AS (
    SELECT
        seg."SegmentedPropertyCategory":"CodeMeaning"::STRING AS "SegmentedPropertyCategory_CodeMeaning"
    FROM
        "IDC"."IDC_V17"."SEGMENTATIONS" AS seg
    INNER JOIN
        "IDC"."IDC_V17"."DICOM_ALL" AS dicom
        ON seg."SOPInstanceUID" = dicom."SOPInstanceUID"
    WHERE
        dicom."Modality" = 'SEG'
        AND dicom."SOPClassUID" = '1.2.840.10008.5.1.4.1.1.66.4'
        AND dicom."access" = 'Public'
)
SELECT
    "SegmentedPropertyCategory_CodeMeaning",
    COUNT(*) AS "Segmentation_Count"
FROM
    "filtered_segmentations"
GROUP BY
    "SegmentedPropertyCategory_CodeMeaning"
ORDER BY
    "Segmentation_Count" DESC
LIMIT 5;