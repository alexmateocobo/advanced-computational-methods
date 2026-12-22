-- Q3  GenAI families per priority year (DOCDB simple family = family_id), with source breakdown
WITH base AS (
  SELECT
    IF(IFNULL(family_id, '-1') IN ('-1', ''), CONCAT('pub:', publication_number), family_id) AS fam_key,
    priority_date, branch_a, branch_b, branch_c, branch_d
  FROM `advanced-computational-methods.genai.q2_genai_set`
),
fam AS (
  SELECT
    fam_key,
    DIV(MIN(NULLIF(priority_date, 0)), 10000) AS prio_year,   -- earliest priority = family priority year
    LOGICAL_OR(branch_a OR branch_b OR branch_c) AS kw,
    LOGICAL_OR(branch_d) AS cpc
  FROM base
  GROUP BY fam_key
)
SELECT
  prio_year,
  COUNT(*)                       AS genai_families,
  COUNTIF(cpc)                   AS with_g06n3_0475,
  COUNTIF(kw AND NOT cpc)        AS keyword_only,
  COUNTIF(cpc AND NOT kw)        AS cpc_only,
  IF(prio_year >= 2023, 'post ChatGPT', 'pre ChatGPT') AS period
FROM fam
WHERE prio_year BETWEEN 2014 AND 2025
GROUP BY prio_year
ORDER BY prio_year;
