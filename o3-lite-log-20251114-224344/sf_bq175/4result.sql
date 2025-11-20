WITH allelic_seg AS (
    /* 1.  All segment-level CNV records from the allelic dataset – chr1 only      */
    SELECT
        "chromosome",
        "start_pos",
        "end_pos",
        "copy_number"
    FROM TCGA_MITELMAN.TCGA_VERSIONED.COPY_NUMBER_SEGMENT_ALLELIC_HG38_GDC_R23
    WHERE "chromosome" = 'chr1'
),
seg_with_cat AS (
    /* 2.  Label each segment by CNV category of interest                          */
    SELECT
        a."chromosome",
        a."start_pos",
        a."end_pos",
        CASE
            WHEN a."copy_number" > 3 THEN 'Amplification'
            WHEN a."copy_number" = 3 THEN 'Gain'
            WHEN a."copy_number" = 1 THEN 'Heterozygous Deletion'
        END AS "category"
    FROM allelic_seg a
    WHERE a."copy_number" IN (1,3) OR a."copy_number" > 3                 -- keep only 3 classes
),
seg_band_overlap AS (
    /* 3.  Intersect segments with cytobands (hg38)                               */
    SELECT
        c."cytoband_name",
        s."category"
    FROM seg_with_cat s
    JOIN TCGA_MITELMAN.PROD.CYTOBANDS_HG38 c
      ON c."chromosome" = s."chromosome"
     AND LEAST(s."end_pos",   c."hg38_stop")
       - GREATEST(s."start_pos", c."hg38_start") > 0          -- real overlap
),
band_cat_freq AS (
    /* 4.  Frequency of each category in every cytoband                           */
    SELECT
        "cytoband_name",
        "category",
        COUNT(*)          AS "freq"
    FROM seg_band_overlap
    GROUP BY "cytoband_name", "category"
),
band_cat_rank AS (
    /* 5.  Rank, per category, the cytobands by descending frequency              */
    SELECT
        "cytoband_name",
        "category",
        "freq",
        RANK() OVER (PARTITION BY "category" ORDER BY "freq" DESC) AS "rnk"
    FROM band_cat_freq
),
qualifying_bands AS (
    /* 6.  Keep cytobands whose rank is ≤ 11 for each of the three categories     */
    SELECT "cytoband_name"
    FROM band_cat_rank
    WHERE "rnk" <= 11
    GROUP BY "cytoband_name"
    HAVING COUNT(DISTINCT "category") = 3          -- must appear in all 3 cat. top-11 lists
)
SELECT
    "cytoband_name"
FROM qualifying_bands
ORDER BY "cytoband_name";