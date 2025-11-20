WITH longest_ref AS (  -- 1. find the reference (contig) with the greatest length
    SELECT 
        "name"   AS ref_name,
        "length" AS ref_length
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_REFERENCE_201703
    ORDER BY "length" DESC
    LIMIT 1
),
variant_calls_on_longest AS (  -- 2. variants on that reference with ≥1 non-reference genotype
    SELECT DISTINCT v."variant_id"
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_201703 v
    JOIN longest_ref r
      ON v."reference_name" = r.ref_name
    , LATERAL FLATTEN(input => v."call")      c          -- expand call array
    , LATERAL FLATTEN(input => c.value:"genotype") g     -- expand genotype array
    WHERE TRY_TO_NUMBER(g.value::string) > 0             -- at least one allele > 0
)
-- 3. compute variant density on the longest reference
SELECT
    r.ref_name                               AS "REFERENCE_NAME",
    r.ref_length                             AS "REFERENCE_LENGTH",
    COUNT(vc."variant_id")                   AS "VARIANT_COUNT",
    ROUND(COUNT(vc."variant_id")::FLOAT / r.ref_length, 4) AS "VARIANT_DENSITY"
FROM longest_ref r
LEFT JOIN variant_calls_on_longest vc
       ON 1=1   -- cross join to aggregate over all variants found on the longest reference
GROUP BY r.ref_name, r.ref_length;