WITH cytoband AS (
    /* Coordinates for cytoband 15q11 on chr15 (hg38) */
    SELECT 
        "hg38_start"  AS "cyto_start",
        "hg38_stop"   AS "cyto_end"
    FROM TCGA_MITELMAN.PROD.CYTOBANDS_HG38
    WHERE "chromosome" = 'chr15'
      AND "cytoband_name" = '15q11'
),
laml_segments AS (
    /* CN segments for TCGA-LAML cases on chr15 (hg38, allelic copy-number) */
    SELECT  
        s."case_barcode",
        s."start_pos",
        s."end_pos",
        s."copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23  s
    WHERE s."project_short_name" = 'TCGA-LAML'
      AND s."chromosome" = 'chr15'
)
SELECT
    seg."case_barcode",
    ROUND(
        SUM(
            seg."copy_number" * 
            (LEAST(seg."end_pos",  c."cyto_end") - GREATEST(seg."start_pos", c."cyto_start") + 1)
        ) 
        / 
        SUM(
            LEAST(seg."end_pos",  c."cyto_end") - GREATEST(seg."start_pos", c."cyto_start") + 1
        ), 
    4) AS "weighted_avg_copy_number"
FROM laml_segments seg
CROSS JOIN cytoband c
/* keep only segments that overlap 15q11 */
WHERE seg."end_pos"   >= c."cyto_start"
  AND seg."start_pos" <= c."cyto_end"
GROUP BY seg."case_barcode"
ORDER BY "weighted_avg_copy_number" DESC;