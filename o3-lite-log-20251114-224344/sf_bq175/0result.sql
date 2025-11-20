/*------------------------------------------------------------
  Cytobands on chromosome 1 in the TCGA-KIRC segment-allelic
  dataset whose frequencies of
    • Amplifications   (copy_number > 3)
    • Gains            (copy_number  = 3)
    • Het. deletions   (copy_number  = 1)
  are each ranked within the TOP-11 (highest counts) among
  all chromosome 1 cytobands.  Intervals are mapped to
  cytobands via genomic-coordinate overlap.
------------------------------------------------------------*/
WITH kidney_seg_chr1 AS (   -- TCGA-KIRC samples, segment-allelic data, chr1 only
    SELECT
        "chromosome"      AS chr,
        "start_pos"       AS start_pos,
        "end_pos"         AS end_pos,
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "chromosome" = 'chr1'          -- chromosome 1 only
),
segment_band_overlap AS (   -- map each segment to overlapping cytobands
    SELECT
        cb."cytoband_name",
        ks."copy_number"
    FROM kidney_seg_chr1           ks
    JOIN TCGA_MITELMAN.PROD.CYTOBANDS_HG38  cb
      ON  cb."chromosome" = ks.chr
      AND GREATEST(ks.start_pos, cb."hg38_start") 
        < LEAST(ks.end_pos,   cb."hg38_stop")     -- non-zero overlap
),
classified AS (             -- classify each overlap into CNV categories
    SELECT
        "cytoband_name",
        CASE
            WHEN "copy_number" > 3 THEN 'Amplification'
            WHEN "copy_number" = 3 THEN 'Gain'
            WHEN "copy_number" = 1 THEN 'HetDeletion'
        END AS category
    FROM segment_band_overlap
    WHERE "copy_number" IN (1,3) OR "copy_number" > 3
),
freq_by_band AS (           -- count events per band & category
    SELECT
        "cytoband_name",
        category,
        COUNT(*) AS freq
    FROM classified
    GROUP BY
        "cytoband_name", category
),
ranked AS (                 -- rank bands within each category by frequency
    SELECT
        "cytoband_name",
        category,
        freq,
        RANK() OVER (PARTITION BY category ORDER BY freq DESC) AS rk
    FROM freq_by_band
),
bands_top11_allcats AS (    -- bands that are top-11 in ALL three categories
    SELECT
        "cytoband_name"
    FROM ranked
    GROUP BY "cytoband_name"
    HAVING MAX(CASE WHEN category = 'Amplification' THEN rk END) <= 11
       AND MAX(CASE WHEN category = 'Gain'          THEN rk END) <= 11
       AND MAX(CASE WHEN category = 'HetDeletion'   THEN rk END) <= 11
)
SELECT DISTINCT
    "cytoband_name"
FROM bands_top11_allcats
ORDER BY "cytoband_name";