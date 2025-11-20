/*--------------------------------------------------------------
Identify chromosome-1 cytobands in the TCGA-KIRC allelic-segment
dataset whose frequencies of Amplifications (>3 copies), Gains
(=3 copies) and Heterozygous Deletions (=1 copy) each rank
within the top 11 across all chromosome-1 cytobands.
--------------------------------------------------------------*/
WITH chr1_segments AS (
    /* 1.  Chromosome-1 segments from the allelic CNV dataset   */
    SELECT
        "chromosome",
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "chromosome" = 'chr1'
),
chr1_cytobands AS (
    /* 2.  Chromosome-1 cytoband definitions (hg38)             */
    SELECT
        "cytoband_name",
        "hg38_start",
        "hg38_stop",
        "chromosome"
    FROM TCGA_MITELMAN.PROD.CYTOBANDS_HG38
    WHERE "chromosome" = 'chr1'
),
segment_cytoband_overlap AS (
    /* 3.  Keep only segments whose copy number fits a category
            and that intersect a cytoband                     */
    SELECT
        cb."cytoband_name",
        cn."copy_number",
        CASE
            WHEN cn."copy_number" > 3 THEN 'Amplification'
            WHEN cn."copy_number" = 3 THEN 'Gain'
            WHEN cn."copy_number" = 1 THEN 'HetDeletion'
        END                                            AS "category"
    FROM chr1_segments cn
    JOIN chr1_cytobands cb
      ON cn."start_pos" <= cb."hg38_stop"
     AND cn."end_pos"   >= cb."hg38_start"
    WHERE cn."copy_number" IN (1,3) OR cn."copy_number" > 3
),
category_counts AS (
    /* 4.  Frequency of each CNV category per cytoband          */
    SELECT
        "cytoband_name",
        "category",
        COUNT(*) AS "freq"
    FROM segment_cytoband_overlap
    GROUP BY
        "cytoband_name",
        "category"
),
category_ranks AS (
    /* 5.  Rank cytobands by frequency within each category     */
    SELECT
        "cytoband_name",
        "category",
        "freq",
        DENSE_RANK() OVER (
            PARTITION BY "category"
            ORDER BY "freq" DESC
        ) AS "rank_in_category"
    FROM category_counts
),
pivot_ranks AS (
    /* 6.  Collect the three ranks per cytoband                 */
    SELECT
        "cytoband_name",
        MAX(CASE WHEN "category" = 'Amplification' THEN "rank_in_category" END) AS "amp_rank",
        MAX(CASE WHEN "category" = 'Gain'           THEN "rank_in_category" END) AS "gain_rank",
        MAX(CASE WHEN "category" = 'HetDeletion'    THEN "rank_in_category" END) AS "het_del_rank"
    FROM category_ranks
    GROUP BY "cytoband_name"
)
SELECT
    "cytoband_name",
    "amp_rank",
    "gain_rank",
    "het_del_rank"
FROM pivot_ranks
WHERE
      "amp_rank"      <= 11
  AND "gain_rank"     <= 11
  AND "het_del_rank"  <= 11
ORDER BY
    "cytoband_name";