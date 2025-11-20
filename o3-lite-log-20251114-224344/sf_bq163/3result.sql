WITH filtered AS (
    SELECT
        "FEATURE_NAME",
        "SEX",
        AVG("X_VALUE") AS avg_x_value
    FROM HTAN_2.HTAN.SCRNASEQ_MSK_SCLC_COMBINED_SAMPLES_CURRENT
    WHERE "CELL_TYPE" = 'epithelial cell'
      AND "CLUSTERS"   = '41'
      AND "DEVELOPMENT_STAGE" = '74-year-old human stage'
      AND "SEX" IN ('female', 'male')
    GROUP BY
        "FEATURE_NAME",
        "SEX"
),
pivoted AS (
    SELECT
        "FEATURE_NAME",
        MAX(CASE WHEN "SEX" = 'female' THEN avg_x_value END) AS female_avg,
        MAX(CASE WHEN "SEX" = 'male'   THEN avg_x_value END) AS male_avg
    FROM filtered
    GROUP BY "FEATURE_NAME"
)
SELECT
    "FEATURE_NAME"                                           AS gene,
    female_avg,
    male_avg,
    female_avg - male_avg                                    AS diff_female_minus_male
FROM pivoted
WHERE female_avg IS NOT NULL
  AND male_avg   IS NOT NULL
ORDER BY diff_female_minus_male DESC
LIMIT 20;