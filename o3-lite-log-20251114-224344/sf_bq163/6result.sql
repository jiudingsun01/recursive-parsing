WITH filtered AS (
    SELECT
        "FEATURE_NAME",
        "SEX",
        AVG("X_VALUE") AS "AVG_EXPR"
    FROM HTAN_2.HTAN.SCRNASEQ_MSK_SCLC_COMBINED_SAMPLES_CURRENT
    WHERE
        "CELL_TYPE"       = 'epithelial cell'
        AND "CLUSTERS"    = '41'
        AND "DEVELOPMENT_STAGE" = '74-year-old human stage'
        AND "SEX" IN ('female','male')
    GROUP BY
        "FEATURE_NAME",
        "SEX"
),
pivoted AS (
    SELECT
        f_female."FEATURE_NAME",
        f_female."AVG_EXPR" AS "FEMALE_AVG",
        f_male."AVG_EXPR"   AS "MALE_AVG",
        (f_female."AVG_EXPR" - f_male."AVG_EXPR") AS "AVG_DIFF"
    FROM filtered f_female
    JOIN filtered f_male
      ON f_female."FEATURE_NAME" = f_male."FEATURE_NAME"
     AND f_female."SEX" = 'female'
     AND f_male."SEX"   = 'male'
)
SELECT
    "FEATURE_NAME",
    ROUND("AVG_DIFF", 4) AS "AVG_DIFF"
FROM pivoted
ORDER BY
    "AVG_DIFF" DESC
LIMIT 20;