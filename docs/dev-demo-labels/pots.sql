-- Puts eight Plant Pots lying in the world into the eight demo stages, overwriting what is planted in them.
-- Replace the ids (1 to 8) with the pots' item ids. k seed kind, w water, g growth, a active.
UPDATE items i JOIN (
  SELECT 1 id, 0 k, 0 w, 0 g, 0 a       -- empty
  UNION ALL SELECT 2, 1, 0, 0, 1        -- Tomato, just planted, dry
  UNION ALL SELECT 3, 1, 4, 0, 1        -- Tomato, planted and watered
  UNION ALL SELECT 4, 2, 3, 2, 1        -- Apple, growing
  UNION ALL SELECT 5, 6, 0, 3, 1        -- Orange, withering
  UNION ALL SELECT 6, 1, 6, 4, 1        -- Tomato, ready
  UNION ALL SELECT 7, 4, 0, 6, 1        -- Banana, ready but dry
  UNION ALL SELECT 8, 9, 6, 0, 1        -- Unknown seed, decoration
) d ON d.id = i.id
SET i.data = JSON_SET(i.data, IF(JSON_TYPE(i.data) = 'ARRAY', '$[0].pot', '$.pot'),
  JSON_OBJECT('active', CAST(d.a AS SIGNED), 'kind', CAST(d.k AS SIGNED),
    'water', CAST(d.w AS SIGNED), 'growth', CAST(d.g AS SIGNED)))
WHERE i.type_uname = 'PlantPot' AND i.x IS NOT NULL;
