WITH repos_with_python AS (
    -- Repositories that use any language whose name contains "python"
    SELECT DISTINCT l."repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS."LANGUAGES" l,
         LATERAL FLATTEN(input => l."language") lang
    WHERE LOWER(lang.value::string) LIKE '%python%'
),
repos_without_python AS (
    -- Repositories that do NOT use any language containing "python"
    SELECT DISTINCT f."repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS."SAMPLE_FILES" f
    WHERE f."repo_name" NOT IN (SELECT "repo_name" FROM repos_with_python)
),
files_with_content AS (
    -- Files (with their contents) that belong to the no-Python repos
    SELECT
        f."repo_name",
        f."path",
        c."content"
    FROM GITHUB_REPOS.GITHUB_REPOS."SAMPLE_FILES"    f
    JOIN GITHUB_REPOS.GITHUB_REPOS."SAMPLE_CONTENTS" c
          ON f."id" = c."id"
    WHERE f."repo_name" IN (SELECT "repo_name" FROM repos_without_python)
)
SELECT
    ROUND(
        COUNT_IF(
            LOWER("path") LIKE '%readme.md%' AND
            LOWER(NVL("content", '')) LIKE '%copyright (c)%'
        )::FLOAT
        / NULLIF(COUNT(*), 0),
        4
    ) AS "proportion"
FROM files_with_content;