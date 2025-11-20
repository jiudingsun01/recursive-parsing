WITH sex_avg AS (
    SELECT
        "FEATURE_NAME",
        "SEX",
        AVG("X_VALUE") AS avg_x_value
    FROM HTAN_2.HTAN.SCRNASEQ_MSK_SCLC_COMBINED_SAMPLES_CURRENT
    WHERE
        "CELL_TYPE" = 'epithelial cell'
        AND "CLUSTERS" = '41'
        AND "DEVELOPMENT_STAGE" = '74-year-old human stage'
        AND "SEX" IN ('female', 'male')
    GROUP BY
        "FEATURE_NAME",
        "SEX"
),
pivot_avg AS (
    SELECT
        "FEATURE_NAME",
        MAX(CASE WHEN "SEX" = 'female' THEN avg_x_value END) AS female_avg,
        MAX(CASE WHEN "SEX" = 'male' THEN avg_x_value END)   AS male_avg
    FROM sex_avg
    GROUP BY
        "FEATURE_NAME"
),
diffs AS (
    SELECT
        "FEATURE_NAME",
        female_avg,
        male_avg,
        female_avg - male_avg AS diff_female_minus_male
    FROM pivot_avg
    WHERE female_avg IS NOT NULL
      AND male_avg   IS NOT NULL
)
SELECT
    "FEATURE_NAME"                                       AS gene,
    ROUND(female_avg, 4)                                 AS female_avg_x_value,
    ROUND(male_avg,   4)                                 AS male_avg_x_value,
    ROUND(diff_female_minus_male, 4)                     AS difference_female_minus_male
FROM diffs
ORDER BY ABS(diff_female_minus_male) DESC
LIMIT 20;