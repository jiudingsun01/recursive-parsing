WITH segment_chr1 AS ( 
    SELECT 
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "chromosome" = 'chr1'
), 
cyto_chr1 AS ( 
    SELECT 
        "cytoband_name",
        "hg38_start",
        "hg38_stop"
    FROM TCGA_MITELMAN.PROD.CYTOBANDS_HG38
    WHERE "chromosome" = 'chr1'
), 
overlap AS ( 
    SELECT 
        c."cytoband_name",
        s."copy_number"
    FROM segment_chr1 s
    JOIN cyto_chr1 c
        ON s."start_pos" <= c."hg38_stop"
       AND s."end_pos"   >= c."hg38_start"
), 
counts AS ( 
    SELECT 
        "cytoband_name",
        SUM(CASE WHEN "copy_number" > 3 THEN 1 ELSE 0 END) AS amplification_count,
        SUM(CASE WHEN "copy_number" = 3 THEN 1 ELSE 0 END) AS gain_count,
        SUM(CASE WHEN "copy_number" = 1 THEN 1 ELSE 0 END) AS heterodel_count
    FROM overlap
    GROUP BY "cytoband_name"
), 
ranked AS ( 
    SELECT 
        *, 
        DENSE_RANK() OVER (ORDER BY amplification_count DESC) AS amplification_rank,
        DENSE_RANK() OVER (ORDER BY gain_count DESC)        AS gain_rank,
        DENSE_RANK() OVER (ORDER BY heterodel_count DESC)   AS heterodel_rank
    FROM counts
) 
SELECT 
    "cytoband_name",
    amplification_count,
    amplification_rank,
    gain_count,
    gain_rank,
    heterodel_count,
    heterodel_rank
FROM ranked
WHERE amplification_rank <= 11
  AND gain_rank         <= 11
  AND heterodel_rank    <= 11
ORDER BY "cytoband_name";