WITH words_filtered AS (          -- 1. candidate words
    SELECT DISTINCT words AS word
    FROM word_list
    WHERE length(words) BETWEEN 4 AND 5      -- 4-5 characters long
      AND substr(words,1,1) = 'r'            -- start with 'r'
),
-- 2. break every word into its individual letters
letters(word, pos, ch) AS (
    SELECT word,
           1,
           substr(word,1,1)
    FROM   words_filtered
    UNION ALL
    SELECT word,
           pos + 1,
           substr(word, pos + 1, 1)
    FROM   letters
    WHERE  pos < length(word)
),
-- 3. build a canonical “signature” = its letters sorted alphabetically
signatures AS (
    SELECT  word,
            ( SELECT group_concat(ch,'')
              FROM   (SELECT ch
                      FROM   letters l2
                      WHERE  l2.word = l.word
                      ORDER  BY ch)
            ) AS signature
    FROM    letters l
    GROUP BY word
),
-- 4. keep only those signatures that appear more than once
signature_counts AS (
    SELECT  signature,
            COUNT(*) AS anagram_count
    FROM    signatures
    GROUP BY signature
    HAVING  COUNT(*) > 1
),
-- 5. final list of words that have at least one anagram partner
words_with_anagrams AS (
    SELECT s.word,
           sc.anagram_count
    FROM   signatures s
    JOIN   signature_counts sc USING(signature)
)
SELECT word,
       anagram_count          -- number of words sharing this signature
FROM   words_with_anagrams
ORDER  BY word                -- alphabetical
LIMIT  10;