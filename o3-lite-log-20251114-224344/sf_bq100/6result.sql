WITH import_blocks AS (
    /* 1 ── extract every multi-line “import ( ... )” block from file contents */
    SELECT
        blk.value::string AS block
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS c,
         LATERAL FLATTEN(
             input => REGEXP_SUBSTR_ALL(
                          c."content",
                          'import\\s*\\([\\s\\S]*?\\)'      /* matches:  import ( … )  */
                      )
         ) blk
    WHERE c."content" ILIKE '%import (%'
), quoted_packages AS (
    /* 2 ── within each block, pull every string enclosed in double quotes */
    SELECT
        REPLACE(pkg.value::string, '"', '') AS package
    FROM import_blocks b,
         LATERAL FLATTEN(
             input => REGEXP_SUBSTR_ALL(
                          b.block,
                          '\"[^\"]+\"'                      /* matches:  "some/package" */
                      )
         ) pkg
    WHERE pkg.value IS NOT NULL
)
SELECT
    package,
    COUNT(*) AS frequency
FROM quoted_packages
WHERE package IS NOT NULL
GROUP BY package
ORDER BY frequency DESC
LIMIT 10;