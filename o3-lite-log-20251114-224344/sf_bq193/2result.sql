WITH repo_langs AS (      -- explode the language array for every repository
    SELECT
        "repo_name",
        l.value::string AS "language"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES,
         LATERAL FLATTEN(input => "language") l
),
readme_lines AS (         -- extract every non-empty, non-comment line from README.md files
    SELECT
        c."sample_repo_name"  AS "repo_name",
        TRIM(f.value::string) AS "line"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS c,
         LATERAL FLATTEN(input => SPLIT(c."content", '\n')) f
    WHERE LOWER(c."sample_path") LIKE '%readme.md'             -- only README.md files
      AND TRIM(f.value::string) <> ''                          -- drop empty lines
      AND NOT REGEXP_LIKE(TRIM(f.value::string), '^(#|//)')    -- exclude comment lines
)
SELECT
    rl."line"                                                             AS "LINE",
    COUNT(*)                                                              AS "FREQUENCY",
    LISTAGG(DISTINCT rpl."language", ',') 
        WITHIN GROUP (ORDER BY rpl."language")                            AS "LANGUAGES"
FROM readme_lines rl
LEFT JOIN repo_langs rpl
       ON rl."repo_name" = rpl."repo_name"
GROUP BY rl."line"
ORDER BY "FREQUENCY" DESC;