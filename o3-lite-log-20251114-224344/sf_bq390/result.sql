/*  Distinct studies in the qin_prostate_repeatability collection that
    (1) have at least one MR series whose description indicates axial T2-weighted imaging, and
    (2) contain anatomical structure segmentations whose SegmentedPropertyType
        includes the phrase “Peripheral zone”.                                       */

WITH peripheral_zone_series AS (   -- series that are segmented as “Peripheral zone”
    SELECT DISTINCT
        s."segmented_SeriesInstanceUID" AS "SeriesInstanceUID"
    FROM
        IDC.IDC_V17.SEGMENTATIONS AS s
    WHERE
        s."segmented_SeriesInstanceUID" IS NOT NULL
        AND LOWER(s."SegmentedPropertyType"::string) LIKE '%peripheral zone%'
), studies_with_peripheral_seg AS (   -- studies that own those series
    SELECT DISTINCT
        d."StudyInstanceUID"
    FROM
        IDC.IDC_V17.DICOM_ALL AS d
    INNER JOIN
        peripheral_zone_series AS p
        ON d."SeriesInstanceUID" = p."SeriesInstanceUID"
    WHERE
        d."collection_id" = 'qin_prostate_repeatability'
), t2_axial_mr_studies AS (           -- studies with axial T2-weighted MR series
    SELECT DISTINCT
        "StudyInstanceUID"
    FROM
        IDC.IDC_V17.DICOM_ALL
    WHERE
        "collection_id" = 'qin_prostate_repeatability'
        AND "Modality" = 'MR'
        AND LOWER(COALESCE("SeriesDescription", '')) LIKE '%t2%'
        AND LOWER(COALESCE("SeriesDescription", '')) LIKE '%ax%'   -- axial
)
SELECT DISTINCT
    t."StudyInstanceUID"
FROM
    t2_axial_mr_studies AS t
JOIN
    studies_with_peripheral_seg AS s
    ON t."StudyInstanceUID" = s."StudyInstanceUID"
ORDER BY
    t."StudyInstanceUID";