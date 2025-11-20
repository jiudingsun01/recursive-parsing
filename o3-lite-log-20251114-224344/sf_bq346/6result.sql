SELECT 
    cat AS "SegmentedPropertyCategory_CodeMeaning",
    COUNT(*) AS "Segmentation_Count"
FROM (
    SELECT
        seg."SegmentedPropertyCategory":"CodeMeaning"::STRING AS cat
    FROM
        IDC.IDC_V17."SEGMENTATIONS" AS seg
    INNER JOIN
        IDC.IDC_V17."DICOM_ALL" AS d
            ON seg."SOPInstanceUID" = d."SOPInstanceUID"
    WHERE
        d."Modality" = 'SEG'
        AND d."SOPClassUID" = '1.2.840.10008.5.1.4.1.1.66.4'
        AND seg."segmented_SeriesInstanceUID" IS NOT NULL
        AND seg."SegmentedPropertyCategory" IS NOT NULL
) AS filtered
GROUP BY
    cat
ORDER BY
    "Segmentation_Count" DESC
LIMIT 5;