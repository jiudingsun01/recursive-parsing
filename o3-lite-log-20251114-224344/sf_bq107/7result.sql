WITH longest_contig AS (   -- 1. identify the longest reference sequence
    SELECT 
        "name"   AS ref_name,
        "length" AS ref_length
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_REFERENCE_201703
    ORDER BY "length" DESC
    LIMIT 1
),
variant_list AS (         -- 2. all variants on that contig having ≥1 genotype > 0
    SELECT DISTINCT 
        t."variant_id",
        lc.ref_length
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_TRANSCRIPTOME_201703  t
    JOIN longest_contig lc
      ON t."reference_name" = lc.ref_name
    CROSS JOIN LATERAL FLATTEN(input => t."call")        AS c
    CROSS JOIN LATERAL FLATTEN(input => c.value:"genotype") AS g
    WHERE g.value::int > 0
)
SELECT 
    ROUND( COUNT(*) / MAX(ref_length), 4 ) AS "variant_density"
FROM variant_list;