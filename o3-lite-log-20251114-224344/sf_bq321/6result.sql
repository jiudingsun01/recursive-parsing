SELECT 
    COUNT(DISTINCT "StudyInstanceUID") AS unique_study_count
FROM 
    IDC.IDC_V17.DICOM_ALL
WHERE 
    LOWER("collection_id") = 'qin_prostate_repeatability'
    AND (
        LOWER("SeriesDescription") = 'dwi'
        OR LOWER("SeriesDescription") = 't2 weighted axial'
        OR LOWER("SeriesDescription") = 'apparent diffusion coefficient'
        OR LOWER("SeriesDescription") = 't2 weighted axial segmentations'
    );