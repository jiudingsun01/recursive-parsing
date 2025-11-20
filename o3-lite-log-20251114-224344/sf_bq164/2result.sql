SELECT 
        "Filename",
        "HTAN Parent Biospecimen ID",
        "Component",
        "File Format",
        "Entity ID",
        "Run ID"
FROM   (
        SELECT  "Filename",
                "HTAN_Parent_Biospecimen_ID"    AS "HTAN Parent Biospecimen ID",
                "Component",
                "File_Format"                   AS "File Format",
                "entityId"                      AS "Entity ID",
                "Run_ID"                        AS "Run ID"
        FROM    HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_SCRNASEQ_LEVEL1_METADATA_CURRENT"

        UNION ALL
        
        SELECT  "Filename",
                "HTAN_Parent_Biospecimen_ID"    AS "HTAN Parent Biospecimen ID",
                "Component",
                "File_Format"                   AS "File Format",
                "entityId"                      AS "Entity ID",
                "Run_ID"                        AS "Run ID"
        FROM    HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_SCRNASEQ_LEVEL2_METADATA_CURRENT"

        UNION ALL
        
        SELECT  "Filename",
                "HTAN_Parent_Biospecimen_ID"    AS "HTAN Parent Biospecimen ID",
                "Component",
                "File_Format"                   AS "File Format",
                "entityId"                      AS "Entity ID",
                "Run_ID"                        AS "Run ID"
        FROM    HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_SCRNASEQ_LEVEL3_METADATA_CURRENT"

        UNION ALL
        
        SELECT  "Filename",
                "HTAN_Parent_Biospecimen_ID"    AS "HTAN Parent Biospecimen ID",
                "Component",
                "File_Format"                   AS "File Format",
                "entityId"                      AS "Entity ID",
                "Run_ID"                        AS "Run ID"
        FROM    HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_SCRNASEQ_LEVEL4_METADATA_CURRENT"

        UNION ALL
        
        SELECT  "Filename",
                "HTAN_Parent_Biospecimen_ID"    AS "HTAN Parent Biospecimen ID",
                "Component",
                "File_Format"                   AS "File Format",
                "entityId"                      AS "Entity ID",
                "Run_ID"                        AS "Run ID"
        FROM    HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_AUXILIARYFILES_METADATA_CURRENT"
       ) AS combined_data
WHERE  "Run ID" = 'HT264P1-S1H2Fc2U1Z1Bs1-H2Bs2-Test';