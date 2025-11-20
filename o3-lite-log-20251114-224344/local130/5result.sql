WITH english_courses AS (
    /* 1.  All English course completions (ClassStatus = 2)               */
    /*     – tie Student_Schedules → Classes → Subjects → Categories      */
    SELECT  ss.StudentID,
            ss.Grade
    FROM    Student_Schedules  ss
    JOIN    Classes            c   ON c.ClassID   = ss.ClassID
    JOIN    Subjects           sb  ON sb.SubjectID = c.SubjectID
    JOIN    Categories         cat ON cat.CategoryID = sb.CategoryID
    WHERE   ss.ClassStatus = 2               -- completed
      AND   cat.CategoryDescription = 'English'   -- English category
),
avg_grades AS (
    /* 2.  Average English grade per student                              */
    SELECT  StudentID,
            AVG(Grade) AS AvgGrade
    FROM    english_courses
    GROUP BY StudentID
),
ranked AS (
    /* 3.  Rank (1 = top grade) and total number of English students      */
    SELECT  a.StudentID,
            a.AvgGrade,
            (SELECT COUNT(*) FROM avg_grades b 
             WHERE b.AvgGrade >= a.AvgGrade)     AS RankPos,
            (SELECT COUNT(*) FROM avg_grades)    AS TotalStudents
    FROM    avg_grades a
),
quintiles AS (
    /* 4.  Assign quintile based on position ÷ total                      */
    SELECT  r.StudentID,
            CASE
                WHEN 1.0 * r.RankPos / r.TotalStudents <= 0.20 THEN 'First'
                WHEN 1.0 * r.RankPos / r.TotalStudents <= 0.40 THEN 'Second'
                WHEN 1.0 * r.RankPos / r.TotalStudents <= 0.60 THEN 'Third'
                WHEN 1.0 * r.RankPos / r.TotalStudents <= 0.80 THEN 'Fourth'
                ELSE 'Fifth'
            END AS Quintile
    FROM    ranked r
)
SELECT  s.StudLastName AS LastName,
        q.Quintile
FROM    quintiles q
JOIN    Students  s ON s.StudentID = q.StudentID
ORDER BY CASE q.Quintile                 -- sort First → Fifth
           WHEN 'First'  THEN 1
           WHEN 'Second' THEN 2
           WHEN 'Third'  THEN 3
           WHEN 'Fourth' THEN 4
           ELSE 5
         END,
         LastName;