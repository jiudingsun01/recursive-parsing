SELECT 
  cat AS "SegmentedPropertyCategory_CodeMeaning",
  COUNT(*) AS "segment_count"
FROM (
    SELECT 
        s."SegmentedPropertyCategory":"CodeMeaning"::STRING AS cat
    FROM 
        IDC.IDC_V17."SEGMENTATIONS" AS s
    JOIN 
        IDC.IDC_V17."DICOM_ALL" AS d
      ON s."SOPInstanceUID" = d."SOPInstanceUID"
    WHERE 
        d."Modality" = 'SEG'
        AND d."SOPClassUID" = '1.2.840.10008.5.1.4.1.1.66.4'
) AS derived
WHERE cat IS NOT NULL
GROUP BY cat
ORDER BY "segment_count" DESC
LIMIT 5;