WITH longest_ref AS (
    -- 1. reference sequence with the greatest length
    SELECT "name",
           "length"
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_REFERENCE_201703
    ORDER BY "length" DESC
    LIMIT 1
),

variants_with_genotype AS (
    -- 2. keep only variant rows that have at least one call with a genotype > 0
    SELECT DISTINCT 
           v."reference_name",
           v."start"                           AS variant_pos        -- position of the variant
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_201703 v,
         LATERAL FLATTEN(input => v."call") c,                       -- expand each call in the calls array
         LATERAL FLATTEN(input => c.value:"genotype") g              -- expand genotype array inside each call
    WHERE g.value::INT > 0                                           -- keep when any allele > 0
)

-- 3. count variants on the longest reference and compute density
SELECT  r."name"                               AS reference_name,
        r."length",
        COALESCE(COUNT(v.variant_pos), 0)      AS variant_count,
        ROUND( COALESCE(COUNT(v.variant_pos),0) / r."length", 4) 
                                             AS variant_density
FROM    longest_ref r
LEFT JOIN variants_with_genotype v
       ON v."reference_name" = r."name"
GROUP BY r."name", r."length";