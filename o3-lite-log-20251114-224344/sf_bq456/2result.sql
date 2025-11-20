SELECT
    DA."PatientID",
    DA."StudyInstanceUID",
    DA."StudyDate",
    QM."findingSite":"CodeMeaning"::string             AS "FindingSite_CodeMeaning",

    MAX(CASE WHEN QM."Quantity":"CodeMeaning"::string = 'Elongation'
             THEN QM."Value" END)                     AS "max_Elongation",

    MAX(CASE WHEN QM."Quantity":"CodeMeaning"::string = 'Flatness'
             THEN QM."Value" END)                     AS "max_Flatness",

    MAX(CASE WHEN QM."Quantity":"CodeMeaning"::string = 'Least Axis in 3D Length'
             THEN QM."Value" END)                     AS "max_Least_Axis_in_3D_Length",

    MAX(CASE WHEN QM."Quantity":"CodeMeaning"::string = 'Major Axis in 3D Length'
             THEN QM."Value" END)                     AS "max_Major_Axis_in_3D_Length",

    MAX(CASE WHEN QM."Quantity":"CodeMeaning"::string = 'Maximum 3D Diameter of a Mesh'
             THEN QM."Value" END)                     AS "max_Max_3D_Diameter_of_Mesh",

    MAX(CASE WHEN QM."Quantity":"CodeMeaning"::string = 'Minor Axis in 3D Length'
             THEN QM."Value" END)                     AS "max_Minor_Axis_in_3D_Length",

    MAX(CASE WHEN QM."Quantity":"CodeMeaning"::string = 'Sphericity'
             THEN QM."Value" END)                     AS "max_Sphericity",

    MAX(CASE WHEN QM."Quantity":"CodeMeaning"::string = 'Surface area of mesh'
             THEN QM."Value" END)                     AS "max_Surface_Area_of_Mesh",

    MAX(CASE WHEN QM."Quantity":"CodeMeaning"::string = 'Surface to Volume Ratio'
             THEN QM."Value" END)                     AS "max_Surface_to_Volume_Ratio",

    MAX(CASE WHEN QM."Quantity":"CodeMeaning"::string = 'Volume from Voxel Summation'
             THEN QM."Value" END)                     AS "max_Volume_from_Voxel_Summation",

    MAX(CASE WHEN QM."Quantity":"CodeMeaning"::string = 'Volume of mesh'
             THEN QM."Value" END)                     AS "max_Volume_of_Mesh"

FROM
    IDC.IDC_V17."DICOM_ALL"                       AS DA
JOIN
    IDC.IDC_V17."QUANTITATIVE_MEASUREMENTS"       AS QM
      ON QM."segmentationInstanceUID" = DA."SOPInstanceUID"

WHERE
    YEAR(DA."StudyDate") = 2001

GROUP BY
    DA."PatientID",
    DA."StudyInstanceUID",
    DA."StudyDate",
    QM."findingSite":"CodeMeaning"::string

ORDER BY
    DA."PatientID",
    DA."StudyInstanceUID",
    DA."StudyDate";