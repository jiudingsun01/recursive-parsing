/*---------------------------------------------------------------------
  Identify chromosome-1 cytobands in the TCGA-KIRC allelic-segment
  dataset that belong to the top-11 most-frequently altered regions
  for amplifications, gains, or heterozygous deletions.
---------------------------------------------------------------------*/
WITH seg_chr1 AS (
    /* 1.  Keep only chromosome-1 segments from the allelic dataset */
    SELECT
        s."start_pos",
        s."end_pos",
        s."copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23 s
    WHERE s."chromosome" = 'chr1'
),
annotated AS (
    /* 2.  Overlap segments with cytobands and classify alteration type */
    SELECT
        c."cytoband_name",
        CASE
            WHEN s."copy_number" > 3 THEN 'AMPLIFICATION'
            WHEN s."copy_number" = 3 THEN 'GAIN'
            WHEN s."copy_number" = 1 THEN 'HET_DEL'
        END AS event_type
    FROM seg_chr1 s
    JOIN TCGA_MITELMAN.PROD.CYTOBANDS_HG38 c
      ON c."chromosome" = 'chr1'
     AND s."start_pos" <= c."hg38_stop"
     AND s."end_pos"   >= c."hg38_start"
    WHERE s."copy_number" IN (1,3) OR s."copy_number" > 3
),
freqs AS (
    /* 3.  Count events of each type per cytoband */
    SELECT
        "cytoband_name",
        SUM(CASE WHEN event_type = 'AMPLIFICATION' THEN 1 ELSE 0 END) AS amp_cnt,
        SUM(CASE WHEN event_type = 'GAIN'          THEN 1 ELSE 0 END) AS gain_cnt,
        SUM(CASE WHEN event_type = 'HET_DEL'       THEN 1 ELSE 0 END) AS hetdel_cnt
    FROM annotated
    GROUP BY "cytoband_name"
),
ranks AS (
    /* 4.  Rank cytobands separately for each alteration class */
    SELECT
        f.*,
        RANK() OVER (ORDER BY amp_cnt   DESC) AS amp_rank,
        RANK() OVER (ORDER BY gain_cnt  DESC) AS gain_rank,
        RANK() OVER (ORDER BY hetdel_cnt DESC) AS hetdel_rank
    FROM freqs f
)
SELECT
    "cytoband_name",
    amp_cnt,
    gain_cnt,
    hetdel_cnt,
    amp_rank,
    gain_rank,
    hetdel_rank
FROM ranks
WHERE amp_rank   <= 11
   OR gain_rank  <= 11
   OR hetdel_rank <= 11
ORDER BY "cytoband_name";