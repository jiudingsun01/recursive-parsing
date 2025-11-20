WITH filtered AS (
    SELECT 
        "reference_bases",
        "start_position"
    FROM HUMAN_GENOME_VARIANTS.HUMAN_GENOME_VARIANTS."_1000_GENOMES_PHASE_3_OPTIMIZED_SCHEMA_VARIANTS_20150220"
    WHERE "reference_bases" IN ('AT','TA')
),

agg AS (
    SELECT
        "reference_bases",
        MIN("start_position") AS "MIN_START_POSITION",
        MAX("start_position") AS "MAX_START_POSITION",
        COUNT(*)            AS "CNT"
    FROM filtered
    GROUP BY "reference_bases"
),

tot AS (
    SELECT SUM("CNT") AS "TOTAL_CNT" FROM agg
)

SELECT
    a."reference_bases",
    a."MIN_START_POSITION",
    a."MAX_START_POSITION",
    ROUND(a."CNT" / t."TOTAL_CNT", 4) AS "PROPORTION"
FROM agg a
CROSS JOIN tot t
ORDER BY a."reference_bases";