SELECT
    d."PatientID",
    d."StudyInstanceUID",
    d."StudyDate",
    q."findingSite":"CodeMeaning"::string                        AS "FindingSite_CodeMeaning",

    MAX(CASE 
            WHEN LOWER(q."Quantity":"CodeMeaning"::string) = 'elongation'                    THEN q."Value" 
        END)                                                   AS "Max_Elongation",
    MAX(CASE 
            WHEN LOWER(q."Quantity":"CodeMeaning"::string) = 'flatness'                      THEN q."Value" 
        END)                                                   AS "Max_Flatness",
    MAX(CASE 
            WHEN LOWER(q."Quantity":"CodeMeaning"::string) = 'least axis in 3d length'       THEN q."Value" 
        END)                                                   AS "Max_Least_Axis_3D_Length",
    MAX(CASE 
            WHEN LOWER(q."Quantity":"CodeMeaning"::string) = 'major axis in 3d length'       THEN q."Value" 
        END)                                                   AS "Max_Major_Axis_3D_Length",
    MAX(CASE 
            WHEN LOWER(q."Quantity":"CodeMeaning"::string) = 'maximum 3d diameter of a mesh' THEN q."Value" 
        END)                                                   AS "Max_Maximum_3D_Diameter_Mesh",
    MAX(CASE 
            WHEN LOWER(q."Quantity":"CodeMeaning"::string) = 'minor axis in 3d length'       THEN q."Value" 
        END)                                                   AS "Max_Minor_Axis_3D_Length",
    MAX(CASE 
            WHEN LOWER(q."Quantity":"CodeMeaning"::string) = 'sphericity'                    THEN q."Value" 
        END)                                                   AS "Max_Sphericity",
    MAX(CASE 
            WHEN LOWER(q."Quantity":"CodeMeaning"::string) = 'surface area of mesh'          THEN q."Value" 
        END)                                                   AS "Max_Surface_Area_of_Mesh",
    MAX(CASE 
            WHEN LOWER(q."Quantity":"CodeMeaning"::string) = 'surface to volume ratio'       THEN q."Value" 
        END)                                                   AS "Max_Surface_to_Volume_Ratio",
    MAX(CASE 
            WHEN LOWER(q."Quantity":"CodeMeaning"::string) = 'volume from voxel summation'   THEN q."Value" 
        END)                                                   AS "Max_Volume_from_Voxel_Summation",
    MAX(CASE 
            WHEN LOWER(q."Quantity":"CodeMeaning"::string) = 'volume of mesh'                THEN q."Value" 
        END)                                                   AS "Max_Volume_of_Mesh"
FROM
    IDC.IDC_V17.DICOM_ALL                AS d
    JOIN IDC.IDC_V17.QUANTITATIVE_MEASUREMENTS AS q
      ON q."segmentationInstanceUID" = d."SOPInstanceUID"
WHERE
    YEAR(d."StudyDate") = 2001
GROUP BY
    d."PatientID",
    d."StudyInstanceUID",
    d."StudyDate",
    q."findingSite":"CodeMeaning"::string
ORDER BY
    d."PatientID",
    d."StudyInstanceUID";