SELECT 
    COUNT(DISTINCT "StudyInstanceUID") AS UNIQUE_STUDY_COUNT
FROM 
    IDC.IDC_V17.DICOM_ALL
WHERE 
    "collection_id" = 'qin_prostate_repeatability'
    AND (
        LOWER("SeriesDescription") IN (
            'dwi',
            't2 weighted axial',
            'apparent diffusion coefficient',
            't2 weighted axial segmentations'
        )
        OR LOWER("SeriesDescription") LIKE '%dwi%'
        OR LOWER("SeriesDescription") LIKE '%t2 weighted axial%'
        OR LOWER("SeriesDescription") LIKE '%apparent diffusion coefficient%'
        OR LOWER("SeriesDescription") LIKE '%t2 weighted axial segmentation%'
    );