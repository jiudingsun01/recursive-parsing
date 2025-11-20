WITH EnglishSubjects AS (
    /* All subjects that belong to the English category                    */
    SELECT  s."SubjectID"
    FROM    "Subjects"  AS s
    JOIN    "Categories" AS c
           ON c."CategoryID" = s."CategoryID"
    WHERE   c."CategoryDescription" = 'English'
            OR c."CategoryID" = 'ENG'
),
CompletedEnglishGrades AS (
    /* Every completion (ClassStatus = 2) of an English class with grade   */
    SELECT  ss."StudentID",
            ss."Grade"
    FROM    "Student_Schedules" AS ss
    JOIN    "Classes"           AS cl
           ON cl."ClassID" = ss."ClassID"
    WHERE   ss."ClassStatus" = 2                 -- completed
      AND   cl."SubjectID" IN (SELECT "SubjectID" FROM EnglishSubjects)
),
StudentAvgGrade AS (
    /* One grade per student: average of all completed English grades      */
    SELECT  "StudentID",
            AVG("Grade") AS avg_grade
    FROM    CompletedEnglishGrades
    GROUP BY "StudentID"
),
TotCnt AS (
    /* Total number of students that completed at least one English course */
    SELECT COUNT(*) AS tot_students
    FROM   StudentAvgGrade
),
Ranked AS (
    /* Rank of each student: # of students with grade >= current grade     */
    SELECT  a."StudentID",
            a.avg_grade,
            (SELECT COUNT(*)
             FROM StudentAvgGrade b
             WHERE b.avg_grade >= a.avg_grade) AS rank_pos
    FROM    StudentAvgGrade a
),
Quintiled AS (
    /* Convert rank / total into quintile labels                           */
    SELECT  r."StudentID",
            CASE
                WHEN 1.0*r.rank_pos/t.tot_students <= 0.20 THEN 'First'
                WHEN 1.0*r.rank_pos/t.tot_students <= 0.40 THEN 'Second'
                WHEN 1.0*r.rank_pos/t.tot_students <= 0.60 THEN 'Third'
                WHEN 1.0*r.rank_pos/t.tot_students <= 0.80 THEN 'Fourth'
                ELSE 'Fifth'
            END AS quintile
    FROM    Ranked r
    CROSS JOIN TotCnt t
)
SELECT  s."StudLastName"         AS LastName,
        q.quintile               AS Quintile
FROM    Quintiled q
JOIN    "Students" s
       ON s."StudentID" = q."StudentID"
ORDER BY CASE q.quintile
           WHEN 'First'  THEN 1
           WHEN 'Second' THEN 2
           WHEN 'Third'  THEN 3
           WHEN 'Fourth' THEN 4
           WHEN 'Fifth'  THEN 5
         END;