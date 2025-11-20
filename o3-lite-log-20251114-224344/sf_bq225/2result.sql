WITH joined AS (
    /* keep only files that have content */
    SELECT
        c."sample_path"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES  f
    JOIN GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS c
          ON f."id" = c."id"
    WHERE c."content" IS NOT NULL
      AND TRIM(c."content") <> ''
),
tagged AS (
    /* map every file to one of the recognised languages via its extension/name */
    SELECT
        CASE
            /* 1. Assembly */
            WHEN LOWER("sample_path") LIKE '%.asm'     OR LOWER("sample_path") LIKE '%.nasm'
                THEN 'Assembly'

            /* 2. C++  (check before C to avoid .hpp/.cpp mis-classification) */
            WHEN LOWER("sample_path") LIKE '%.c++'
              OR LOWER("sample_path") LIKE '%.cpp'
              OR LOWER("sample_path") LIKE '%.h++'
              OR LOWER("sample_path") LIKE '%.hpp'
                THEN 'C++'

            /* 3. C */
            WHEN LOWER("sample_path") LIKE '%.c'
              OR LOWER("sample_path") LIKE '%.h'
                THEN 'C'

            /* 4. C# */
            WHEN LOWER("sample_path") LIKE '%.cs'                              THEN 'C#'

            /* 5. CSS */
            WHEN LOWER("sample_path") LIKE '%.css'                             THEN 'CSS'

            /* 6. Clojure */
            WHEN LOWER("sample_path") LIKE '%.clj'                             THEN 'Clojure'

            /* 7. Common Lisp */
            WHEN LOWER("sample_path") LIKE '%.lisp'                            THEN 'Common Lisp'

            /* 8. D */
            WHEN LOWER("sample_path") LIKE '%.d'                               THEN 'D'

            /* 9. Dart */
            WHEN LOWER("sample_path") LIKE '%.dart'                            THEN 'Dart'

            /*10. Dockerfile (special-case file name) */
            WHEN LOWER("sample_path") LIKE '%/dockerfile'
              OR LOWER("sample_path") LIKE 'dockerfile'
              OR LOWER("sample_path") LIKE '%.dockerfile'
                THEN 'Dockerfile'

            /*11. Elixir */
            WHEN LOWER("sample_path") LIKE '%.ex'  OR LOWER("sample_path") LIKE '%.exs'
                THEN 'Elixir'

            /*12. Erlang */
            WHEN LOWER("sample_path") LIKE '%.erl'                             THEN 'Erlang'

            /*13. Go */
            WHEN LOWER("sample_path") LIKE '%.go'                              THEN 'Go'

            /*14. Groovy */
            WHEN LOWER("sample_path") LIKE '%.groovy'                          THEN 'Groovy'

            /*15. HTML */
            WHEN LOWER("sample_path") LIKE '%.html' OR LOWER("sample_path") LIKE '%.htm'
                THEN 'HTML'

            /*16. Haskell */
            WHEN LOWER("sample_path") LIKE '%.hs'                              THEN 'Haskell'

            /*17. Haxe */
            WHEN LOWER("sample_path") LIKE '%.hx'                              THEN 'Haxe'

            /*18. JSON */
            WHEN LOWER("sample_path") LIKE '%.json'                            THEN 'JSON'

            /*19. Java */
            WHEN LOWER("sample_path") LIKE '%.java'                            THEN 'Java'

            /*20. JavaScript */
            WHEN LOWER("sample_path") LIKE '%.js'
              OR LOWER("sample_path") LIKE '%.cjs'
                THEN 'JavaScript'

            /*21. Julia */
            WHEN LOWER("sample_path") LIKE '%.jl'                              THEN 'Julia'

            /*22. Kotlin */
            WHEN LOWER("sample_path") LIKE '%.kt'
              OR LOWER("sample_path") LIKE '%.ktm'
              OR LOWER("sample_path") LIKE '%.kts'
                THEN 'Kotlin'

            /*23. Lua */
            WHEN LOWER("sample_path") LIKE '%.lua'                             THEN 'Lua'

            /*24. MATLAB  (.m – avoid .pm) */
            WHEN (LOWER("sample_path") LIKE '%.m' AND NOT LOWER("sample_path") LIKE '%.pm')
              OR LOWER("sample_path") LIKE '%.matlab'
                THEN 'MATLAB'

            /*25. Markdown */
            WHEN LOWER("sample_path") LIKE '%.md'
              OR LOWER("sample_path") LIKE '%.markdown'
              OR LOWER("sample_path") LIKE '%.mdown'
                THEN 'Markdown'

            /*26. PHP */
            WHEN LOWER("sample_path") LIKE '%.php'                             THEN 'PHP'

            /*27. PowerShell */
            WHEN LOWER("sample_path") LIKE '%.ps1'
              OR LOWER("sample_path") LIKE '%.psd1'
              OR LOWER("sample_path") LIKE '%.psm1'
                THEN 'PowerShell'

            /*28. Python */
            WHEN LOWER("sample_path") LIKE '%.py'                              THEN 'Python'

            /*29. R */
            WHEN LOWER("sample_path") LIKE '%.r'                               THEN 'R'

            /*30. Ruby */
            WHEN LOWER("sample_path") LIKE '%.rb'                              THEN 'Ruby'

            /*31. Rust */
            WHEN LOWER("sample_path") LIKE '%.rs'                              THEN 'Rust'

            /*32. SCSS */
            WHEN LOWER("sample_path") LIKE '%.scss'                            THEN 'SCSS'

            /*33. SQL */
            WHEN LOWER("sample_path") LIKE '%.sql'                             THEN 'SQL'

            /*34. Sass */
            WHEN LOWER("sample_path") LIKE '%.sass'                            THEN 'Sass'

            /*35. Scala */
            WHEN LOWER("sample_path") LIKE '%.scala'                           THEN 'Scala'

            /*36. Shell */
            WHEN LOWER("sample_path") LIKE '%.sh'  OR LOWER("sample_path") LIKE '%.bash'
                THEN 'Shell'

            /*37. Swift */
            WHEN LOWER("sample_path") LIKE '%.swift'                           THEN 'Swift'

            /*38. TypeScript */
            WHEN LOWER("sample_path") LIKE '%.ts'                              THEN 'TypeScript'

            /*39. Vue */
            WHEN LOWER("sample_path") LIKE '%.vue'                             THEN 'Vue'

            /*40. XML */
            WHEN LOWER("sample_path") LIKE '%.xml'                             THEN 'XML'

            /*41. YAML */
            WHEN LOWER("sample_path") LIKE '%.yml' OR LOWER("sample_path") LIKE '%.yaml'
                THEN 'YAML'

            ELSE NULL
        END AS language
    FROM joined
)
SELECT
    language,
    COUNT(*) AS file_count
FROM tagged
WHERE language IS NOT NULL
GROUP BY language
ORDER BY file_count DESC
LIMIT 10;