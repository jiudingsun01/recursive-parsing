/* ------------------------------------------------------------------
   Cytobands on chromosome 1 whose frequencies of
     • Amplifications (copy_number ≥ 4),
     • Gains          (copy_number  = 3), or
     • Heterozygous Deletions (copy_number = 1)
   are each within the top 11 of their respective categories in the
   TCGA-MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
   dataset (TCGA-KIRC segment-allelic resource).
-------------------------------------------------------------------*/
WITH kirc_seg_chr1 AS (
    /* All kidney CNV segments on chromosome 1 (allelic dataset)   */
    SELECT
        "chromosome"        AS "chr",
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "chromosome" = 'chr1'
),  

kirc_categorised AS (
    /* Classify segments into Amplification, Gain, Het-del         */
    SELECT
        *
      , CASE
            WHEN "copy_number" >= 4 THEN 'AMPLIFICATION'
            WHEN "copy_number"  = 3 THEN 'GAIN'
            WHEN "copy_number"  = 1 THEN 'HET_DEL'
        END AS "cnv_class"
    FROM kirc_seg_chr1
    WHERE "copy_number" IN (1,3) OR "copy_number" >= 4
),  

seg_to_band AS (
    /* Intersect segments with cytobands on chromosome 1           */
    SELECT
        b."cytoband_name",
        kc."cnv_class"
    FROM kirc_categorised kc
    JOIN TCGA_MITELMAN.PROD.CYTOBANDS_HG38 b
      ON  b."chromosome" = kc."chr"
     AND kc."start_pos" <= b."hg38_stop"
     AND kc."end_pos"   >= b."hg38_start"
),  

band_class_freq AS (
    /* Count events per (band, class)                              */
    SELECT
        "cytoband_name",
        "cnv_class",
        COUNT(*) AS "freq"
    FROM seg_to_band
    GROUP BY
        "cytoband_name",
        "cnv_class"
),  

band_class_rank AS (
    /* Rank cytobands by frequency within each class               */
    SELECT
        "cytoband_name",
        "cnv_class",
        DENSE_RANK() OVER (PARTITION BY "cnv_class" ORDER BY "freq" DESC) AS "rank_within_class"
    FROM band_class_freq
),  

top11_each_class AS (
    /* Keep only cytobands in top 11 for each individual class     */
    SELECT DISTINCT "cytoband_name"
    FROM band_class_rank
    WHERE "rank_within_class" <= 11
)

/* Final list of cytobands (deduplicated)                         */
SELECT DISTINCT
    "cytoband_name"
FROM top11_each_class
ORDER BY "cytoband_name";