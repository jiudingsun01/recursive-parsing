WITH cte AS (
    SELECT
        da."PatientID",
        da."StudyInstanceUID",
        da."StudyDate",
        qm."findingSite":"CodeMeaning"::STRING                        AS finding_site_cm,
        LOWER(qm."Quantity":"CodeMeaning"::STRING)                   AS qty_cm,
        qm."Value"                                                   AS val
    FROM
        IDC.IDC_V17."DICOM_ALL"                AS da
    JOIN
        IDC.IDC_V17."QUANTITATIVE_MEASUREMENTS" AS qm
      ON qm."segmentationInstanceUID" = da."SOPInstanceUID"
    WHERE
        da."StudyDate" BETWEEN '2001-01-01' AND '2001-12-31'
)

SELECT
    "PatientID",
    "StudyInstanceUID",
    "StudyDate",
    finding_site_cm                                              AS "FindingSite_CodeMeaning",
    MAX(CASE WHEN qty_cm = 'elongation'                     THEN val END) AS "Max_Elongation",
    MAX(CASE WHEN qty_cm = 'flatness'                       THEN val END) AS "Max_Flatness",
    MAX(CASE WHEN qty_cm = 'least axis in 3d length'        THEN val END) AS "Max_Least_Axis_in_3D_Length",
    MAX(CASE WHEN qty_cm = 'major axis in 3d length'        THEN val END) AS "Max_Major_Axis_in_3D_Length",
    MAX(CASE WHEN qty_cm = 'maximum 3d diameter of a mesh'  THEN val END) AS "Max_Maximum_3D_Diameter_of_a_Mesh",
    MAX(CASE WHEN qty_cm = 'minor axis in 3d length'        THEN val END) AS "Max_Minor_Axis_in_3D_Length",
    MAX(CASE WHEN qty_cm = 'sphericity'                     THEN val END) AS "Max_Sphericity",
    MAX(CASE WHEN qty_cm = 'surface area of mesh'           THEN val END) AS "Max_Surface_Area_of_Mesh",
    MAX(CASE WHEN qty_cm = 'surface to volume ratio'        THEN val END) AS "Max_Surface_to_Volume_Ratio",
    MAX(CASE WHEN qty_cm = 'volume from voxel summation'    THEN val END) AS "Max_Volume_from_Voxel_Summation",
    MAX(CASE WHEN qty_cm = 'volume of mesh'                 THEN val END) AS "Max_Volume_of_Mesh"
FROM
    cte
GROUP BY
    "PatientID",
    "StudyInstanceUID",
    "StudyDate",
    finding_site_cm
ORDER BY
    "PatientID",
    "StudyInstanceUID";