SELECT 
    COUNT(DISTINCT "StudyInstanceUID") AS UNIQUE_STUDY_COUNT
FROM IDC.IDC_V17.DICOM_PIVOT
WHERE LOWER("SegmentedPropertyTypeCodeSequence") = '15825003'
  AND LOWER("collection_id") IN ('community', 'nsclc_radiomics');