WITH EnglishGrades AS (
    /* 1.  Gather every English-course grade that has been completed                */
    SELECT  st.StudLastName   AS LastName,
            ss.Grade
    FROM    Student_Schedules   ss
    JOIN    Students            st  ON st.StudentID = ss.StudentID
    JOIN    Classes             cl  ON cl.ClassID   = ss.ClassID
    JOIN    Subjects            sb  ON sb.SubjectID = cl.SubjectID
    JOIN    Categories          ct  ON ct.CategoryID = sb.CategoryID
    WHERE   ss.ClassStatus      = 2           -- completed
      AND   ct.CategoryDescription = 'English' -- English courses
),
Ranked AS (
    /* 2.  For every grade, count how many grades are ≥ it and the overall total   */
    SELECT  LastName,
            Grade,
            COUNT(*) OVER (ORDER BY Grade DESC) AS rank_cnt,   -- ≥ current grade
            COUNT(*) OVER ()                    AS total_cnt
    FROM    EnglishGrades
)
SELECT  LastName,
        CASE
            WHEN 1.0 * rank_cnt / total_cnt <= 0.20 THEN 'First'
            WHEN 1.0 * rank_cnt / total_cnt <= 0.40 THEN 'Second'
            WHEN 1.0 * rank_cnt / total_cnt <= 0.60 THEN 'Third'
            WHEN 1.0 * rank_cnt / total_cnt <= 0.80 THEN 'Fourth'
            ELSE                                          'Fifth'
        END AS Quintile
FROM    Ranked
ORDER BY CASE
            WHEN 1.0 * rank_cnt / total_cnt <= 0.20 THEN 1
            WHEN 1.0 * rank_cnt / total_cnt <= 0.40 THEN 2
            WHEN 1.0 * rank_cnt / total_cnt <= 0.60 THEN 3
            WHEN 1.0 * rank_cnt / total_cnt <= 0.80 THEN 4
            ELSE                                          5
         END;