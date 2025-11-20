WITH files AS (
    SELECT
        LOWER(REGEXP_REPLACE("path", '^.*\.([^.]+)$', '\\1'))              AS ext,   -- file extension
        ("path")                                                          AS full_path,
        (LENGTH("path") - LENGTH(REPLACE("path", '/', '')))               AS depth  -- directory depth (# of '/')
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES
),
deep_files AS (
    SELECT
        ext,
        COUNT(*) AS file_count
    FROM files
    WHERE depth > 10
      AND ext IN ('py', 'c', 'ipynb', 'java', 'js')
    GROUP BY ext
)
SELECT
    ext  AS file_type,
    file_count
FROM deep_files
ORDER BY file_count DESC
LIMIT 1;