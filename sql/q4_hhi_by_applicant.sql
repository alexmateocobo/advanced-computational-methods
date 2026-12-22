-- Q4  Starter HHI per priority year over applicants (fractional family counting)
WITH base AS (
  SELECT
    IF(IFNULL(family_id, '-1') IN ('-1', ''), CONCAT('pub:', publication_number), family_id) AS fam_key,
    priority_date, assignee_harmonized
  FROM `advanced-computational-methods.genai.q2_genai_set`
),
fam_year AS (
  SELECT fam_key, DIV(MIN(NULLIF(priority_date, 0)), 10000) AS prio_year
  FROM base
  GROUP BY fam_key
),
fam_app AS (                                   -- distinct applicants across all members of a family
  SELECT DISTINCT b.fam_key, UPPER(TRIM(a.name)) AS applicant
  FROM base AS b, UNNEST(b.assignee_harmonized) AS a
  WHERE a.name IS NOT NULL AND TRIM(a.name) != ''
),
weighted AS (                                  -- each family = 1, split equally among co-applicants
  SELECT fa.applicant, fy.prio_year,
         1 / COUNT(*) OVER (PARTITION BY fa.fam_key) AS w
  FROM fam_app AS fa
  JOIN fam_year AS fy USING (fam_key)
  WHERE fy.prio_year BETWEEN 2014 AND 2025
),
app_year AS (
  SELECT prio_year, applicant, SUM(w) AS fam_frac
  FROM weighted
  GROUP BY prio_year, applicant
),
shares AS (
  SELECT prio_year, applicant, fam_frac,
         fam_frac / SUM(fam_frac) OVER (PARTITION BY prio_year) AS s
  FROM app_year
)
SELECT
  prio_year,
  ROUND(SUM(fam_frac))            AS families_with_applicant,
  COUNT(*)                        AS n_applicants,
  ROUND(10000 * SUM(s * s), 1)    AS hhi,                 -- 0 to 10,000 scale
  ROUND(1 / SUM(s * s), 1)        AS equivalent_n_firms,
  ARRAY_AGG(STRUCT(applicant, ROUND(100 * s, 2) AS share_pct) ORDER BY s DESC LIMIT 5) AS top5
FROM shares
GROUP BY prio_year
ORDER BY prio_year;
