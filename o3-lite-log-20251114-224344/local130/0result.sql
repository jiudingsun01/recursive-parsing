WITH english_subjects AS (
    /* 1.  Find all English subject IDs */
    SELECT "SubjectID"
    FROM   "Subjects"
    WHERE  "CategoryID" = (
              SELECT "CategoryID"
              FROM   "Categories"
              WHERE  "CategoryDescription" = 'English'
           )
),
completed_english AS (
    /* 2.  Grades earned for completed English classes (ClassStatus = 2) */
    SELECT  ss."StudentID",
            st."StudLastName",
            ss."Grade"
    FROM    "Student_Schedules" ss
    JOIN    "Classes"         c   ON c."ClassID"   = ss."ClassID"
    JOIN    english_subjects  es  ON es."SubjectID" = c."SubjectID"
    JOIN    "Students"        st  ON st."StudentID" = ss."StudentID"
    WHERE   ss."ClassStatus" = 2          -- completed
),
student_best_grade AS (
    /* 3.  If a student finished multiple English courses, keep only the best grade */
    SELECT  "StudentID",
            "StudLastName",
            MAX("Grade") AS "Grade"
    FROM    completed_english
    GROUP BY "StudentID", "StudLastName"
),
totals AS (
    /* 4.  Total number of students who completed at least one English course */
    SELECT COUNT(*) AS total_students
    FROM   student_best_grade
),
ranked AS (
    /* 5.  For every student, count how many students scored >= that student */
    SELECT  sbg."StudLastName",
            sbg."Grade",
            (SELECT COUNT(*)
               FROM student_best_grade sbg2
              WHERE sbg2."Grade" >= sbg."Grade") AS better_or_equal
    FROM    student_best_grade sbg
)
SELECT
    "StudLastName",
    CASE
        WHEN 1.0 * better_or_equal / total_students <= 0.20 THEN 'First'
        WHEN 1.0 * better_or_equal / total_students <= 0.40 THEN 'Second'
        WHEN 1.0 * better_or_equal / total_students <= 0.60 THEN 'Third'
        WHEN 1.0 * better_or_equal / total_students <= 0.80 THEN 'Fourth'
        ELSE 'Fifth'
    END AS "Quintile"
FROM   ranked, totals
ORDER BY
    CASE
        WHEN 1.0 * better_or_equal / total_students <= 0.20 THEN 1
        WHEN 1.0 * better_or_equal / total_students <= 0.40 THEN 2
        WHEN 1.0 * better_or_equal / total_students <= 0.60 THEN 3
        WHEN 1.0 * better_or_equal / total_students <= 0.80 THEN 4
        ELSE 5
    END;