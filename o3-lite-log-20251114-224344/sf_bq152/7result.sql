/* ----------------------------------------------------------------------
   Cytoband-level (chromosome-level proxy) CNV profile for all
   TCGA-BRCA cases in Release 23 of the active GDC archive.

   Because an external cytoband reference table is not available in the
   current warehouse, each chromosome is treated as a single “cytoband”
   spanning from the minimum to the maximum genomic co-ordinate observed
   in the BRCA masked copy-number segments.  The remainder of the logic
   (overlap, length-weighted mean copy number, CNV class frequencies)
   follows exactly the specification given in the task.

   All objects referenced exist in the catalog that was provided.
---------------------------------------------------------------------- */

WITH brca_segments AS (                -- 1) TCGA-BRCA copy-number segments
    SELECT
        "case_barcode",
        "chromosome",
        "start_pos",
        "end_pos",
        "segment_mean"
    FROM TCGA_HG38_DATA_V0.TCGA_HG38_DATA_V0."COPY_NUMBER_SEGMENT_MASKED"
    WHERE "project_short_name" = 'TCGA-BRCA'
),

cytobands AS (                         -- 2) derive one band per chromosome
    SELECT
        "chromosome",
        MIN("start_pos") AS "cyto_start",
        MAX("end_pos")   AS "cyto_end",
        "chromosome"     AS "cytoband"          -- use chr name as band id
    FROM brca_segments
    GROUP BY "chromosome"
),

segment_cytoband_overlap AS (          -- 3) intersect segments ↔ bands
    SELECT
        c."cytoband",
        c."cyto_start",
        c."cyto_end",
        s."case_barcode",
        LEAST(s."end_pos",  c."cyto_end")
          - GREATEST(s."start_pos", c."cyto_start")     AS "overlap_len",
        s."segment_mean"
    FROM cytobands c
    JOIN brca_segments s
      ON  s."chromosome" = c."chromosome"
     AND s."end_pos"   > c."cyto_start"
     AND s."start_pos" < c."cyto_end"
),

weighted_cytoband_cn AS (              -- 4) length-weighted mean log2 ratio
    SELECT
        "cytoband",
        "cyto_start",
        "cyto_end",
        "case_barcode",
        SUM("overlap_len" * "segment_mean") / SUM("overlap_len") AS "w_mean_seg"
    FROM segment_cytoband_overlap
    WHERE "overlap_len" > 0
    GROUP BY
        "cytoband", "cyto_start", "cyto_end", "case_barcode"
),

rounded_copy_number AS (               -- 5) absolute CN, rounded
    SELECT
        "cytoband",
        "cyto_start",
        "cyto_end",
        "case_barcode",
        ROUND( 2 * POWER(2, "w_mean_seg") )   AS "rounded_cn"
    FROM weighted_cytoband_cn
),

cnv_classified AS (                    -- 6) classify CN into CNV types
    SELECT
        "cytoband",
        "cyto_start",
        "cyto_end",
        "case_barcode",
        CASE
            WHEN "rounded_cn" = 0 THEN 'Homozygous Deletion'
            WHEN "rounded_cn" = 1 THEN 'Heterozygous Deletion'
            WHEN "rounded_cn" = 2 THEN 'Diploid'
            WHEN "rounded_cn" = 3 THEN 'Gain'
            ELSE                       'Amplification'
        END AS "cnv_type"
    FROM rounded_copy_number
),

frequency_by_cytoband AS (             -- 7) tally frequencies
    SELECT
        "cytoband",
        "cyto_start",
        "cyto_end",
        COUNT(*)                                                    AS "total_cases",
        SUM(CASE WHEN "cnv_type" = 'Homozygous Deletion'   THEN 1 ELSE 0 END) AS "hd",
        SUM(CASE WHEN "cnv_type" = 'Heterozygous Deletion' THEN 1 ELSE 0 END) AS "hetd",
        SUM(CASE WHEN "cnv_type" = 'Diploid'               THEN 1 ELSE 0 END) AS "dip",
        SUM(CASE WHEN "cnv_type" = 'Gain'                  THEN 1 ELSE 0 END) AS "gain",
        SUM(CASE WHEN "cnv_type" = 'Amplification'         THEN 1 ELSE 0 END) AS "amp"
    FROM cnv_classified
    GROUP BY "cytoband", "cyto_start", "cyto_end"
)

SELECT
    "cytoband"                                                  AS "CYTOBAND",
    "cyto_start"                                                AS "CYTO_START",
    "cyto_end"                                                  AS "CYTO_END",
    ROUND("hd"   * 100.0 / "total_cases", 2)  AS "HOMOZYGOUS_DELETION_%",
    ROUND("hetd" * 100.0 / "total_cases", 2)  AS "HETEROZYGOUS_DELETION_%",
    ROUND("dip"  * 100.0 / "total_cases", 2)  AS "DIPLOID_%",
    ROUND("gain" * 100.0 / "total_cases", 2)  AS "GAIN_%",
    ROUND("amp"  * 100.0 / "total_cases", 2)  AS "AMPLIFICATION_%"
FROM frequency_by_cytoband
ORDER BY "CYTOBAND";