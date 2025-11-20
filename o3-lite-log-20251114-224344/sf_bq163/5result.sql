SELECT
    "FEATURE_NAME"                                                  AS gene,
    ROUND(AVG(CASE WHEN "SEX" = 'female' THEN "X_VALUE" END), 4)    AS female_avg_x_value,
    ROUND(AVG(CASE WHEN "SEX" = 'male'   THEN "X_VALUE" END), 4)    AS male_avg_x_value,
    ROUND(
        AVG(CASE WHEN "SEX" = 'female' THEN "X_VALUE" END) -
        AVG(CASE WHEN "SEX" = 'male'   THEN "X_VALUE" END), 4
    )                                                               AS diff_female_minus_male
FROM HTAN_2.HTAN.SCRNASEQ_MSK_SCLC_COMBINED_SAMPLES_CURRENT
WHERE "CLUSTERS" = '41'
  AND "CELL_TYPE" = 'epithelial cell'
  AND "DEVELOPMENT_STAGE" = '74-year-old human stage'
  AND "SEX" IN ('female','male')
GROUP BY "FEATURE_NAME"
HAVING COUNT(DISTINCT "SEX") = 2
ORDER BY diff_female_minus_male DESC
LIMIT 20;