WITH english_subjects AS (
    SELECT "SubjectID"
    FROM "Subjects"
    WHERE "CategoryID" = 'ENG'                      -- English courses
),
english_classes AS (
    SELECT "ClassID"
    FROM "Classes"
    WHERE "SubjectID" IN (SELECT "SubjectID" FROM english_subjects)
),
english_completions AS (                            -- completed English-course grades
    SELECT ss."StudentID",
           st."StudLastName"      AS "LastName",
           ss."Grade"
    FROM   "Student_Schedules"  ss
    JOIN   english_classes       ec  ON ec."ClassID" = ss."ClassID"
    JOIN   "Students"            st  ON st."StudentID" = ss."StudentID"
    WHERE  ss."ClassStatus" = 2                       -- 2 = Completed
      AND  ss."Grade" IS NOT NULL
),
totals AS (                                          -- total number of completed grades
    SELECT COUNT(*) AS tot_cnt FROM english_completions
),
ranked AS (                                          -- rank based on descending grade
    SELECT e."LastName",
           e."Grade",
           (SELECT COUNT(*)
            FROM english_completions x
            WHERE x."Grade" >= e."Grade") AS rnk
    FROM english_completions e
),
ratio AS (                                           -- rank / total  (0–1 scale)
    SELECT  "LastName",
            1.0 * rnk / (SELECT tot_cnt FROM totals) AS pct
    FROM    ranked
)
SELECT  "LastName",
        CASE
            WHEN pct <= 0.20 THEN 'First'            -- top 20 %
            WHEN pct <= 0.40 THEN 'Second'           -- 21–40 %
            WHEN pct <= 0.60 THEN 'Third'            -- 41–60 %
            WHEN pct <= 0.80 THEN 'Fourth'           -- 61–80 %
            ELSE                'Fifth'              -- bottom 20 %
        END AS "Quintile"
FROM    ratio
ORDER BY
        CASE                                          -- order First … Fifth
            WHEN pct <= 0.20 THEN 1
            WHEN pct <= 0.40 THEN 2
            WHEN pct <= 0.60 THEN 3
            WHEN pct <= 0.80 THEN 4
            ELSE 5
        END,
        "LastName";