-- Origin of the first filing per publication, from the earliest priority claim.
-- origin_office = office prefix of the earliest priority claim (application or publication number);
-- publications without any claim are first filings themselves, so their own publishing office is used.
-- from_claim = TRUE when the origin comes from a priority claim.
-- Then the result is added to genai.eda_slim_geo (second statement). Run both statements in order.
CREATE OR REPLACE TABLE `advanced-computational-methods.genai.eda_slim_origin` AS
WITH j AS (
  SELECT
    s.publication_number,
    p.country_code AS office,
    (SELECT AS STRUCT c.application_number AS app, c.publication_number AS pub
       FROM UNNEST(p.priority_claim) c
      WHERE c.application_number IS NOT NULL OR c.publication_number IS NOT NULL
      ORDER BY IF(c.filing_date IS NULL OR c.filing_date = 0, 99999999, c.filing_date)
      LIMIT 1) AS fc
  FROM `advanced-computational-methods.genai.eda_slim` AS s
  JOIN `patents-public-data.patents.publications` AS p USING (publication_number)
)
SELECT
  publication_number,
  COALESCE(NULLIF(SPLIT(fc.app, '-')[SAFE_OFFSET(0)], ''), NULLIF(SPLIT(fc.pub, '-')[SAFE_OFFSET(0)], ''), office) AS origin_office,
  fc.app IS NOT NULL OR fc.pub IS NOT NULL AS from_claim
FROM j;

CREATE OR REPLACE TABLE `advanced-computational-methods.genai.eda_slim_geo` AS
SELECT g.*, o.origin_office, o.from_claim
FROM `advanced-computational-methods.genai.eda_slim_geo` AS g
JOIN `advanced-computational-methods.genai.eda_slim_origin` AS o USING (publication_number);
