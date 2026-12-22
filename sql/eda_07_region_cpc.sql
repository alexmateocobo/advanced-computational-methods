-- EDA 7  Region of first filing by CPC subclass, two periods (family counts)
-- Region = office of the family's FIRST FILING (earliest priority claim), a proxy for where the invention originates.
-- Family origin = most frequent origin among its members, preferring national offices over EP and WO.
-- EPO / PCT = first filing at the European Patent Office or as a PCT application (origin not resolved to a country).
-- Use region_total to compute each region's share per subclass and relative specialisation in pandas.
-- Subclasses with fewer than 5,000 families overall are dropped.
WITH fam AS (
  SELECT
    fam_key, prio_year, has_g06n, has_core, in_pool, subs, offices,
    (SELECT o FROM UNNEST(origins) AS o GROUP BY o ORDER BY o IN ('WO', 'EP'), COUNT(*) DESC LIMIT 1) AS origin
  FROM (
    SELECT
      IF(IFNULL(family_id, '-1') IN ('-1', ''), CONCAT('pub:', publication_number), family_id) AS fam_key,
      DIV(MIN(priority_date), 10000) AS prio_year,
      ARRAY_AGG(origin_office) AS origins,
      ARRAY_CONCAT_AGG(subclasses) AS subs,
      ARRAY_AGG(DISTINCT IF(office IN ('US', 'CN', 'EP', 'JP', 'KR', 'WO'), office, 'Other')) AS offices,
      LOGICAL_OR(has_g06n) AS has_g06n, LOGICAL_OR(has_core) AS has_core, LOGICAL_OR(in_pool) AS in_pool
    FROM `advanced-computational-methods.genai.eda_slim_geo`
    GROUP BY fam_key
  )
),
reg AS (
  SELECT f.*, COALESCE(m.region, 'Other') AS region
  FROM fam AS f LEFT JOIN `advanced-computational-methods.genai.region_map` AS m ON m.country_code = f.origin
),
fam_p AS (
  SELECT fam_key, region, subs, IF(prio_year <= 2019, '2010-2019', '2020-2025') AS period
  FROM reg WHERE prio_year BETWEEN 2010 AND 2025
),
totals AS (SELECT period, region, COUNT(*) AS region_total FROM fam_p GROUP BY period, region),
by_sub AS (
  SELECT period, region, sub AS subclass, COUNT(DISTINCT fam_key) AS families
  FROM fam_p, UNNEST(subs) AS sub
  GROUP BY period, region, subclass
)
SELECT b.period, b.region, b.subclass, b.families, t.region_total
FROM by_sub AS b JOIN totals AS t USING (period, region)
WHERE b.subclass IN (SELECT subclass FROM by_sub GROUP BY subclass HAVING SUM(families) >= 5000)
ORDER BY b.period, b.region, b.families DESC;
