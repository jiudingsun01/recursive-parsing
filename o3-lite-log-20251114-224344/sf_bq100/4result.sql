WITH IMPORT_BLOCKS AS (
    /* 1.  Get every text blob that contains at least one            *
     *     “import ( … )” block and capture all such blocks.         */
    SELECT
        regexp_substr_all("content", 'import\\s*\\([^)]*\\)', 1, 1, 'e') AS "blocks"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE "binary" = FALSE
), FLATTENED_BLOCKS AS (
    /* 2.  One row per individual “import ( … )” block                */
    SELECT
        f.value::string AS "block"
    FROM IMPORT_BLOCKS,
         LATERAL FLATTEN(INPUT => "blocks") f
), LINES AS (
    /* 3.  Split each block into its separate lines                   */
    SELECT
        TRIM(l.value)::string AS "line"
    FROM FLATTENED_BLOCKS,
         LATERAL FLATTEN(
             INPUT => SPLIT(
                 /* drop leading "import (" and trailing ")"          */
                 REGEXP_REPLACE("block", '^import\\s*\\(|\\)$', ''), 
                 '\n'
             )
         ) l
), PACKAGES AS (
    /* 4.  Extract package names that appear inside double quotes     */
    SELECT
        REGEXP_SUBSTR("line", '"([^"]+)"', 1, 1, 'e', 1) AS "package"
    FROM LINES
)
SELECT
    "package"                AS "package_name",
    COUNT(*)                 AS "frequency"
FROM PACKAGES
WHERE "package" IS NOT NULL            /* ignore lines without quotes */
GROUP BY "package"
ORDER BY "frequency" DESC
LIMIT 10;