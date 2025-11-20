WITH typed_files AS (
    SELECT
        CASE
            WHEN LOWER(sf."path") RLIKE '.*\\.(asm|nasm)$'                              THEN 'Assembly'
            WHEN LOWER(sf."path") RLIKE '.*\\.(c|h)$'                                   THEN 'C'
            WHEN LOWER(sf."path") RLIKE '.*\\.cs$'                                      THEN 'C#'
            WHEN LOWER(sf."path") RLIKE '.*\\.(c\\+\\+|cpp|h\\+\\+|hpp)$'               THEN 'C++'
            WHEN LOWER(sf."path") RLIKE '.*\\.css$'                                     THEN 'CSS'
            WHEN LOWER(sf."path") RLIKE '.*\\.clj$'                                     THEN 'Clojure'
            WHEN LOWER(sf."path") RLIKE '.*\\.lisp$'                                    THEN 'Common Lisp'
            WHEN LOWER(sf."path") RLIKE '.*\\.d$'                                       THEN 'D'
            WHEN LOWER(sf."path") RLIKE '.*\\.dart$'                                    THEN 'Dart'
            WHEN LOWER(sf."path") RLIKE '(^|/|\\\\)dockerfile$|.*\\.dockerfile$'        THEN 'Dockerfile'
            WHEN LOWER(sf."path") RLIKE '.*\\.(ex|exs)$'                                THEN 'Elixir'
            WHEN LOWER(sf."path") RLIKE '.*\\.erl$'                                     THEN 'Erlang'
            WHEN LOWER(sf."path") RLIKE '.*\\.go$'                                      THEN 'Go'
            WHEN LOWER(sf."path") RLIKE '.*\\.groovy$'                                  THEN 'Groovy'
            WHEN LOWER(sf."path") RLIKE '.*\\.(html?|htm)$'                             THEN 'HTML'
            WHEN LOWER(sf."path") RLIKE '.*\\.hs$'                                      THEN 'Haskell'
            WHEN LOWER(sf."path") RLIKE '.*\\.hx$'                                      THEN 'Haxe'
            WHEN LOWER(sf."path") RLIKE '.*\\.json$'                                    THEN 'JSON'
            WHEN LOWER(sf."path") RLIKE '.*\\.java$'                                    THEN 'Java'
            WHEN LOWER(sf."path") RLIKE '.*\\.(js|cjs)$'                                THEN 'JavaScript'
            WHEN LOWER(sf."path") RLIKE '.*\\.jl$'                                      THEN 'Julia'
            WHEN LOWER(sf."path") RLIKE '.*\\.(kt|ktm|kts)$'                            THEN 'Kotlin'
            WHEN LOWER(sf."path") RLIKE '.*\\.lua$'                                     THEN 'Lua'
            WHEN LOWER(sf."path") RLIKE '.*\\.(matlab|m)$'                              THEN 'MATLAB'
            WHEN LOWER(sf."path") RLIKE '.*\\.(md|markdown|mdown)$'                     THEN 'Markdown'
            WHEN LOWER(sf."path") RLIKE '.*\\.php$'                                     THEN 'PHP'
            WHEN LOWER(sf."path") RLIKE '.*\\.(ps1|psd1|psm1)$'                         THEN 'PowerShell'
            WHEN LOWER(sf."path") RLIKE '.*\\.py$'                                      THEN 'Python'
            WHEN LOWER(sf."path") RLIKE '.*\\.r$'                                       THEN 'R'
            WHEN LOWER(sf."path") RLIKE '.*\\.rb$'                                      THEN 'Ruby'
            WHEN LOWER(sf."path") RLIKE '.*\\.rs$'                                      THEN 'Rust'
            WHEN LOWER(sf."path") RLIKE '.*\\.scss$'                                    THEN 'SCSS'
            WHEN LOWER(sf."path") RLIKE '.*\\.sql$'                                     THEN 'SQL'
            WHEN LOWER(sf."path") RLIKE '.*\\.sass$'                                    THEN 'Sass'
            WHEN LOWER(sf."path") RLIKE '.*\\.scala$'                                   THEN 'Scala'
            WHEN LOWER(sf."path") RLIKE '.*\\.(sh|bash)$'                               THEN 'Shell'
            WHEN LOWER(sf."path") RLIKE '.*\\.swift$'                                   THEN 'Swift'
            WHEN LOWER(sf."path") RLIKE '.*\\.ts$'                                      THEN 'TypeScript'
            WHEN LOWER(sf."path") RLIKE '.*\\.vue$'                                     THEN 'Vue'
            WHEN LOWER(sf."path") RLIKE '.*\\.xml$'                                     THEN 'XML'
            WHEN LOWER(sf."path") RLIKE '.*\\.(yml|yaml)$'                              THEN 'YAML'
        END AS lang
    FROM   GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES    sf
    JOIN   GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS sc
           ON sf."id" = sc."id"
    WHERE  sc."content" IS NOT NULL
      AND  LENGTH(sc."content") > 0
)
SELECT
    lang AS "language",
    COUNT(*) AS "file_count"
FROM typed_files
WHERE lang IS NOT NULL
GROUP BY lang
ORDER BY "file_count" DESC
LIMIT 10;