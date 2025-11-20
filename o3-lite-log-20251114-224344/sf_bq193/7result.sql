WITH readme_lines AS (
    /* 1. grab every (non–empty, non–comment) line coming from any README.md file */
    SELECT
        sf."repo_name",
        TRIM(fl.value::string)             AS line
    FROM
        GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES     sf
        JOIN GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS sc
              ON sf."id" = sc."id"
        , LATERAL FLATTEN(input => SPLIT(sc."content", '\n')) fl
    WHERE
        LOWER(sf."path") LIKE '%readme.md'                       -- only README.md
        AND TRIM(fl.value::string) <> ''                         -- skip empty
        AND NOT REGEXP_LIKE(TRIM(fl.value::string), '^\\s*#')     -- skip “# …”
        AND NOT REGEXP_LIKE(TRIM(fl.value::string), '^\\s*//')    -- skip “// …”
),
repo_languages AS (
    /* 2. explode language arrays so each repo/language is one row */
    SELECT
        l."repo_name",
        TRIM(flg.value::string) AS language
    FROM
        GITHUB_REPOS.GITHUB_REPOS.LANGUAGES l,
        LATERAL FLATTEN(input => TRY_PARSE_JSON(l."language")) flg
    WHERE
        flg.value IS NOT NULL
)
SELECT
    rl.line,
    COUNT(*)                                            AS frequency,
    LISTAGG(DISTINCT rl_lang.language, ',') 
        WITHIN GROUP (ORDER BY rl_lang.language)        AS languages
FROM
    readme_lines rl
    LEFT JOIN repo_languages rl_lang
        ON rl."repo_name" = rl_lang."repo_name"
GROUP BY
    rl.line
ORDER BY
    frequency DESC;