WITH filtered_segments AS (
    SELECT
        s."SegmentedPropertyCategory":"CodeMeaning"::STRING AS "SegmentedPropertyCategory_CodeMeaning"
    FROM
        "IDC"."IDC_V17"."SEGMENTATIONS" AS s
    JOIN
        "IDC"."IDC_V17"."DICOM_ALL" AS d
      ON s."SOPInstanceUID" = d."SOPInstanceUID"
    WHERE
        d."Modality" = 'SEG'
        AND d."SOPClassUID" = '1.2.840.10008.5.1.4.1.1.66.4'
        AND s."SegmentedPropertyCategory" IS NOT NULL
)
SELECT
    "SegmentedPropertyCategory_CodeMeaning",
    COUNT(*) AS "Segment_Count"
FROM
    filtered_segments
GROUP BY
    "SegmentedPropertyCategory_CodeMeaning"
ORDER BY
    "Segment_Count" DESC
LIMIT 5;