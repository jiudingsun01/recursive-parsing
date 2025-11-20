SELECT 
    COUNT(DISTINCT "StudyInstanceUID") AS "unique_StudyInstanceUIDs"
FROM
    IDC.IDC_V17.DICOM_PIVOT
WHERE
    "collection_id" = 'qin_prostate_repeatability'
    AND UPPER(TRIM("SeriesDescription")) IN (
        'DWI',
        'T2 WEIGHTED AXIAL',
        'APPARENT DIFFUSION COEFFICIENT',
        'T2 WEIGHTED AXIAL SEGMENTATIONS'
    );