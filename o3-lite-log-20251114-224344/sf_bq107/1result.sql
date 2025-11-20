WITH longest_ref AS (  -- 1. reference (contig) with the greatest length
    SELECT 
        "name",
        "length"
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_REFERENCE_201703
    ORDER BY "length" DESC
    LIMIT 1
), 
present_variants AS (  -- 2. variants on that reference with any genotype > 0
    SELECT DISTINCT v."variant_id"
    FROM GENOMICS_CANNABIS.GENOMICS_CANNABIS.MNPR01_201703            AS v
    JOIN longest_ref                                                   lr
      ON v."reference_name" = lr."name"
    , LATERAL FLATTEN(input => v."call")                               f_call
    , LATERAL FLATTEN(input => f_call.value:"genotype")                f_gt
    WHERE f_gt.value::INT > 0                                          -- genotype > 0
)
-- 3. compute variant density
SELECT
    lr."name"                             AS "reference_name",
    lr."length"                           AS "reference_length",
    COALESCE(COUNT(pv."variant_id"), 0)   AS "variant_count",
    ROUND(
        COALESCE(COUNT(pv."variant_id"), 0)::FLOAT / lr."length", 4
    )                                     AS "variant_density"
FROM longest_ref lr
LEFT JOIN present_variants pv
ON 1=1
GROUP BY
    lr."name",
    lr."length";