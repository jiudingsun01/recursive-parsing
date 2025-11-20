WITH English_Completions AS (
    /* 1.  Every completion of an English course together with the student’s grade */
    SELECT  ss.StudentID,
            s.StudLastName,
            ss.Grade
    FROM    "Student_Schedules"  ss
    JOIN    "Classes"            c   ON c."ClassID"   = ss."ClassID"
    JOIN    "Subjects"           su  ON su."SubjectID"= c."SubjectID"
    JOIN    "Categories"         ca  ON ca."CategoryID" = su."CategoryID"
    JOIN    "Students"           s   ON s."StudentID" = ss."StudentID"
    WHERE   ss."ClassStatus" = 2                           -- completed
      AND   (ca."CategoryDescription" = 'English'          -- English courses
             OR ca."CategoryID" = 'ENG')
),
TotalCnt AS (                       -- 2.  Total number of completed-English records
    SELECT COUNT(*) AS tot FROM English_Completions
),
Ranked AS (                         -- 3.  Position of each record, highest grade = 1
    SELECT  ec.StudLastName,
            ec.Grade,
            RANK() OVER (ORDER BY ec.Grade DESC) AS rnk
    FROM    English_Completions ec
),
Quintiled AS (                      -- 4.  Convert position to quintile label
    SELECT  r.StudLastName,
            CASE
                WHEN 1.0*(r.rnk-1)/t.tot < 0.20 THEN 'First'
                WHEN 1.0*(r.rnk-1)/t.tot < 0.40 THEN 'Second'
                WHEN 1.0*(r.rnk-1)/t.tot < 0.60 THEN 'Third'
                WHEN 1.0*(r.rnk-1)/t.tot < 0.80 THEN 'Fourth'
                ELSE                                   'Fifth'
            END AS Quintile
    FROM    Ranked r
    CROSS JOIN TotalCnt t
)
SELECT DISTINCT
       StudLastName AS "LastName",
       Quintile
FROM   Quintiled
ORDER BY CASE Quintile
            WHEN 'First'  THEN 1
            WHEN 'Second' THEN 2
            WHEN 'Third'  THEN 3
            WHEN 'Fourth' THEN 4
            WHEN 'Fifth'  THEN 5
         END,
         "LastName";