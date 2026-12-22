-- EDA 10  Region of first filing by CPC symbol inside G06N, two periods (family counts)
-- Region = office of the family's first filing (earliest priority claim); family origin = most frequent origin
-- among its members, preferring national offices over EP and WO.
-- region_total = G06N families of the region in the period (denominator for a within-G06N specialisation index).
-- Symbols with fewer than 1,000 families overall are dropped.
WITH pubs AS (
  SELECT
    g.family_id, g.publication_number, g.priority_date, g.origin_office,
    ARRAY(SELECT c FROM UNNEST(s.cpc_codes) AS c WHERE STARTS_WITH(c, 'G06N')) AS g06n_codes
  FROM `advanced-computational-methods.genai.eda_slim_geo` AS g
  JOIN `advanced-computational-methods.genai.eda_slim` AS s USING (publication_number)
  WHERE g.has_g06n
),
fam AS (
  SELECT
    fam_key, prio_year, codes,
    (SELECT o FROM UNNEST(origins) AS o GROUP BY o ORDER BY o IN ('WO', 'EP'), COUNT(*) DESC LIMIT 1) AS origin
  FROM (
    SELECT
      IF(IFNULL(family_id, '-1') IN ('-1', ''), CONCAT('pub:', publication_number), family_id) AS fam_key,
      DIV(MIN(priority_date), 10000) AS prio_year,
      ARRAY_AGG(origin_office) AS origins,
      ARRAY_CONCAT_AGG(g06n_codes) AS codes
    FROM pubs
    GROUP BY fam_key
  )
),
reg AS (
  SELECT f.fam_key, f.codes, COALESCE(m.region, 'Other') AS region,
         IF(f.prio_year <= 2019, '2010-2019', '2020-2025') AS period
  FROM fam AS f
  LEFT JOIN `advanced-computational-methods.genai.region_map` AS m ON m.country_code = f.origin
  WHERE f.prio_year BETWEEN 2010 AND 2025
),
totals AS (SELECT period, region, COUNT(*) AS region_total FROM reg GROUP BY period, region),
by_sym AS (
  SELECT period, region, code AS symbol, COUNT(DISTINCT fam_key) AS families
  FROM (SELECT DISTINCT fam_key, period, region, code FROM reg, UNNEST(codes) AS code)
  GROUP BY period, region, symbol
)
SELECT b.period, b.region, b.symbol, b.families, t.region_total
FROM by_sym AS b JOIN totals AS t USING (period, region)
WHERE b.symbol IN (SELECT symbol FROM by_sym GROUP BY symbol HAVING SUM(families) >= 1000)
ORDER BY b.period, b.region, b.families DESC;
