/*  Step-by-step logic
    1. Limit the allelic segments to chr1.         
    2. Intersect each segment with chr1 cytobands (hg38 coordinates).              
    3. Classify every intersecting segment as Amplification (>3 copies), 
       Gain (=3 copies) or Heterozygous Deletion (=1 copy).                  
    4. Count how many events of each class fall in every cytoband.                
    5. Rank cytobands within each class by descending frequency (dense_rank).     
    6. Keep cytobands whose rank is ≤ 11 simultaneously for all three classes.   */
WITH joined_events AS (   -- segments overlapping each cytoband on chr1
    SELECT
        cb."cytoband_name",
        CASE
            WHEN seg."copy_number" > 3 THEN 'Amplification'
            WHEN seg."copy_number" = 3 THEN 'Gain'
            WHEN seg."copy_number" = 1 THEN 'Heterozygous Deletion'
        END AS category
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23 seg
    JOIN TCGA_MITELMAN.PROD.CYTOBANDS_HG38 cb
      ON  seg."chromosome"      = cb."chromosome"
      AND seg."start_pos"       <= cb."hg38_stop"
      AND seg."end_pos"         >= cb."hg38_start"
    WHERE seg."chromosome" = 'chr1'              -- chr1 only
      AND seg."copy_number" IN (1,3)             -- het-del or gain
          OR seg."copy_number" > 3               -- amp
), freq_per_band AS (      -- frequency of each class per cytoband
    SELECT
        "cytoband_name",
        category,
        COUNT(*) AS freq
    FROM joined_events
    GROUP BY "cytoband_name", category
), ranked_bands AS (       -- rank cytobands inside each class
    SELECT
        "cytoband_name",
        category,
        freq,
        DENSE_RANK() OVER (PARTITION BY category ORDER BY freq DESC) AS rank_in_class
    FROM freq_per_band
), pivot_ranks AS (        -- collect the three ranks side-by-side
    SELECT
        "cytoband_name",
        MAX(CASE WHEN category = 'Amplification'        THEN rank_in_class END) AS amp_rank,
        MAX(CASE WHEN category = 'Gain'                 THEN rank_in_class END) AS gain_rank,
        MAX(CASE WHEN category = 'Heterozygous Deletion' THEN rank_in_class END) AS hetdel_rank
    FROM ranked_bands
    GROUP BY "cytoband_name"
)
SELECT
    "cytoband_name"
FROM pivot_ranks
WHERE amp_rank    <= 11
  AND gain_rank   <= 11
  AND hetdel_rank <= 11
ORDER BY "cytoband_name";