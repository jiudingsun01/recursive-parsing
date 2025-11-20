WITH
-- 1. keep unique words that start with 'r' and are 4-5 letters long
words_filtered AS (
    SELECT DISTINCT words AS word
    FROM word_list
    WHERE length(words) BETWEEN 4 AND 5
      AND substr(words,1,1) = 'r'
),
-- 2. split every chosen word into its individual characters
recursive_split(word,pos,ch) AS (
    SELECT word, 1, substr(word,1,1)
    FROM words_filtered
    UNION ALL
    SELECT word,
           pos+1,
           substr(word,pos+1,1)
    FROM recursive_split
    WHERE pos+1 <= length(word)
),
-- 3. build a “signature” for each word by alphabetically sorting its letters
sorted_keys AS (
    SELECT word,
           (SELECT group_concat(ch,'')
              FROM (SELECT ch
                      FROM recursive_split r2
                     WHERE r2.word = r.word
                     ORDER BY ch)
           ) AS sig
    FROM recursive_split AS r
    GROUP BY word
),
-- 4. keep only those signatures that occur more than once (=> anagram groups)
anagram_groups AS (
    SELECT sig, COUNT(*) AS grp_cnt
    FROM sorted_keys
    GROUP BY sig
    HAVING COUNT(*) > 1
),
-- 5. attach anagram counts to each qualifying word (exclude the word itself)
candidates AS (
    SELECT sk.word,
           ag.grp_cnt - 1 AS anagram_count
    FROM sorted_keys AS sk
    JOIN anagram_groups AS ag
      ON sk.sig = ag.sig
)
-- 6. return the first 10 words alphabetically with their anagram counts
SELECT word,
       anagram_count
FROM   candidates
ORDER  BY word
LIMIT 10;