SELECT
    d."PatientID",
    d."StudyInstanceUID",
    d."StudyDate",
    qm."findingSite":"CodeMeaning"::string                    AS "FindingSite_CodeMeaning",

    MAX(CASE WHEN LOWER(qm."Quantity":"CodeMeaning"::string) = 'elongation'                       THEN qm."Value" END) AS "Max_Elongation",
    MAX(CASE WHEN LOWER(qm."Quantity":"CodeMeaning"::string) = 'flatness'                         THEN qm."Value" END) AS "Max_Flatness",
    MAX(CASE WHEN LOWER(qm."Quantity":"CodeMeaning"::string) = 'least axis in 3d length'          THEN qm."Value" END) AS "Max_Least_Axis_in_3D_Length",
    MAX(CASE WHEN LOWER(qm."Quantity":"CodeMeaning"::string) = 'major axis in 3d length'          THEN qm."Value" END) AS "Max_Major_Axis_in_3D_Length",
    MAX(CASE WHEN LOWER(qm."Quantity":"CodeMeaning"::string) = 'maximum 3d diameter of a mesh'    THEN qm."Value" END) AS "Max_Maximum_3D_Diameter_of_a_Mesh",
    MAX(CASE WHEN LOWER(qm."Quantity":"CodeMeaning"::string) = 'minor axis in 3d length'          THEN qm."Value" END) AS "Max_Minor_Axis_in_3D_Length",
    MAX(CASE WHEN LOWER(qm."Quantity":"CodeMeaning"::string) = 'sphericity'                       THEN qm."Value" END) AS "Max_Sphericity",
    MAX(CASE WHEN LOWER(qm."Quantity":"CodeMeaning"::string) = 'surface area of mesh'             THEN qm."Value" END) AS "Max_Surface_Area_of_Mesh",
    MAX(CASE WHEN LOWER(qm."Quantity":"CodeMeaning"::string) = 'surface to volume ratio'          THEN qm."Value" END) AS "Max_Surface_to_Volume_Ratio",
    MAX(CASE WHEN LOWER(qm."Quantity":"CodeMeaning"::string) = 'volume from voxel summation'      THEN qm."Value" END) AS "Max_Volume_from_Voxel_Summation",
    MAX(CASE WHEN LOWER(qm."Quantity":"CodeMeaning"::string) = 'volume of mesh'                   THEN qm."Value" END) AS "Max_Volume_of_Mesh"

FROM
    "IDC"."IDC_V17"."DICOM_ALL"                 AS d
JOIN
    "IDC"."IDC_V17"."QUANTITATIVE_MEASUREMENTS" AS qm
      ON qm."segmentationInstanceUID" = d."SOPInstanceUID"

WHERE
    d."StudyDate" >= '2001-01-01'
    AND d."StudyDate" <  '2002-01-01'

GROUP BY
    d."PatientID",
    d."StudyInstanceUID",
    d."StudyDate",
    qm."findingSite":"CodeMeaning"::string

ORDER BY
    d."PatientID",
    d."StudyInstanceUID",
    d."StudyDate",
    "FindingSite_CodeMeaning";