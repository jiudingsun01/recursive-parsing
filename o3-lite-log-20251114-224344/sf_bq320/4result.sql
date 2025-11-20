SELECT 
    COUNT(DISTINCT "StudyInstanceUID") AS "unique_study_count"
FROM 
    IDC.IDC_V17.DICOM_PIVOT
WHERE 
    UPPER(TRIM("SegmentedPropertyTypeCodeSequence")) = '15825003'
    AND UPPER(TRIM("collection_id")) IN ('COMMUNITY', 'NSCLC_RADIOMICS');