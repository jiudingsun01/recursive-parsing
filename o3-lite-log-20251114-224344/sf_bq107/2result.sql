WITH longest AS (
    -- 1. find the reference sequence with the greatest length
    SELECT 
        "name"   AS reference_name,
        "length"
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS."MNPR01_REFERENCE_201703"
    ORDER BY "length" DESC
    LIMIT 1
), variant_ids AS (
    -- 2. keep variants on that reference that have at least one call with genotype > 0
    SELECT DISTINCT v."variant_id"
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS."MNPR01_TRANSCRIPTOME_201703" v
    JOIN longest l
      ON v."reference_name" = l.reference_name
    ,     LATERAL FLATTEN(input => v."call")  c          -- expand calls
    ,     LATERAL FLATTEN(input => c.value:"genotype") g -- expand genotype array
    WHERE g.value::INT > 0                               -- genotype contains non-zero allele
), counts AS (
    -- 3. count qualifying variants
    SELECT COUNT(*) AS variant_count
    FROM variant_ids
)
-- 4. compute variant density = variants / reference length
SELECT 
    l.reference_name,
    l."length",
    c.variant_count,
    ROUND(c.variant_count / l."length", 4) AS variant_density
FROM longest l
CROSS JOIN counts c;