WITH readme_lines AS (
    /* 1. obtain every non-empty, non-comment line from README.md files */
    SELECT
        sf."repo_name",
        TRIM(ln.value::string) AS line
    FROM "GITHUB_REPOS"."GITHUB_REPOS"."SAMPLE_FILES"      sf
    JOIN "GITHUB_REPOS"."GITHUB_REPOS"."SAMPLE_CONTENTS"   sc
          ON sc."id" = sf."id"
    , LATERAL SPLIT_TO_TABLE(sc."content", '\n') ln         -- split file into lines
    WHERE LOWER(sf."path") LIKE '%readme.md'               -- only README.md files
      AND TRIM(ln.value::string) <> ''                     -- exclude empty lines
      AND NOT REGEXP_LIKE(TRIM(ln.value::string), '^(\\s*)(#|//)')  -- exclude comment lines
),
repo_languages AS (
    /* 2. list languages per repository */
    SELECT DISTINCT
        l."repo_name",
        COALESCE(f.key::string, f.value::string) AS language_name
    FROM "GITHUB_REPOS"."GITHUB_REPOS"."LANGUAGES" l,
         LATERAL FLATTEN(input => l."language", outer => TRUE) f
    WHERE COALESCE(f.key::string, f.value::string) IS NOT NULL
),
line_repo_lang AS (
    /* 3. associate each line with its repo and that repo’s languages */
    SELECT DISTINCT
        rl.line,
        rl."repo_name"              AS repo_name,
        rl_lang.language_name
    FROM readme_lines rl
    LEFT JOIN repo_languages rl_lang
           ON rl."repo_name" = rl_lang."repo_name"
)
SELECT
    line                                         AS "LINE_TEXT",
    COUNT(DISTINCT repo_name)                    AS "FREQUENCY",
    LISTAGG(language_name, ',') 
        WITHIN GROUP (ORDER BY language_name)    AS "LANGUAGES"
FROM line_repo_lang
GROUP BY line
ORDER BY "FREQUENCY" DESC;