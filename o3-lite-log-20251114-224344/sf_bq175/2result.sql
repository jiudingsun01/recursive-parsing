/*---------------------------------------------------------------------------
  1.  Filter the segment-allelic CNV data to chromosome 1 and the TCGA-KIRC
      kidney-cancer cohort.
  2.  Intersect each CNV segment with hg38 cytobands on chromosome 1.
  3.  Classify every overlapping segment into:
         • Amplification  : copy_number  > 3
         • Gain           : copy_number  = 3
         • Het Deletion   : copy_number  = 1
  4.  Count the number of overlapping segments per cytoband & category.
  5.  Rank cytobands (within each category) by descending frequency.
  6.  Keep only cytobands whose rank is ≤ 11 in ALL THREE categories.
---------------------------------------------------------------------------*/
WITH seg_filtered AS (   -- TCGA-KIRC allelic segments on chr1
    SELECT
        "chromosome",
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "chromosome" = 'chr1'
      AND "project_short_name" = 'TCGA-KIRC'          -- kidney clear-cell cohort
),
cytobands AS (           -- hg38 cytobands on chr1
    SELECT
        "cytoband_name",
        "hg38_start",
        "hg38_stop"
    FROM TCGA_MITELMAN.PROD.CYTOBANDS_HG38
    WHERE "chromosome" = 'chr1'
),
overlaps AS (            -- intersect segments with cytobands & classify CNV
    SELECT
        cb."cytoband_name",
        CASE
            WHEN s."copy_number" > 3 THEN 'Amplification'
            WHEN s."copy_number" = 3 THEN 'Gain'
            WHEN s."copy_number" = 1 THEN 'Heterozygous Deletion'
        END                               AS "cnv_category",
        COUNT(*)                          AS "freq"
    FROM seg_filtered s
    JOIN cytobands   cb
      ON s."start_pos" <= cb."hg38_stop"
     AND s."end_pos"   >= cb."hg38_start"
    WHERE s."copy_number" IN (1,3) OR s."copy_number" > 3
    GROUP BY cb."cytoband_name",
             "cnv_category"
),
ranked AS (              -- rank cytobands within each category
    SELECT
        "cytoband_name",
        "cnv_category",
        "freq",
        RANK() OVER (PARTITION BY "cnv_category"
                     ORDER BY "freq" DESC) AS "rank_in_category"
    FROM overlaps
),
pivoted AS (             -- collect ranks per cytoband
    SELECT
        "cytoband_name",
        MAX( CASE WHEN "cnv_category" = 'Amplification'
                   THEN "rank_in_category" END )        AS "amplification_rank",
        MAX( CASE WHEN "cnv_category" = 'Gain'
                   THEN "rank_in_category" END )        AS "gain_rank",
        MAX( CASE WHEN "cnv_category" = 'Heterozygous Deletion'
                   THEN "rank_in_category" END )        AS "het_deletion_rank"
    FROM ranked
    GROUP BY "cytoband_name"
)
SELECT
    "cytoband_name",
    "amplification_rank",
    "gain_rank",
    "het_deletion_rank"
FROM   pivoted
WHERE  "amplification_rank"   <= 11
  AND  "gain_rank"            <= 11
  AND  "het_deletion_rank"    <= 11
ORDER BY "cytoband_name";