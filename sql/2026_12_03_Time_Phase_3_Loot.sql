-- Apply manually after 2026_12_03_Planar_Encounter_Loot.sql.
-- Separate the Deathbringer and warboar encounters from the other Phase 3
-- bosses that share their native loot tables. Preserve the existing entries.
INSERT INTO loottable
    (name, mincash, maxcash, avgcoin, done, min_expansion, max_expansion,
     content_flags, content_flags_disabled)
SELECT proposed.name, b.mincash, b.maxcash, b.avgcoin, b.done,
       b.min_expansion, b.max_expansion, b.content_flags, b.content_flags_disabled
FROM loottable b
JOIN (
    SELECT 14304 AS base_id, 'PQ Time Phase 3 Named' AS name
    UNION ALL SELECT 14306, 'PQ Time Phase 3 Skullsmash'
) proposed ON proposed.base_id = b.id
LEFT JOIN loottable existing ON existing.name = proposed.name
WHERE existing.id IS NULL;

SET @phase3_named = (SELECT MIN(id) FROM loottable WHERE name = 'PQ Time Phase 3 Named');
SET @phase3_skullsmash = (SELECT MIN(id) FROM loottable WHERE name = 'PQ Time Phase 3 Skullsmash');

INSERT INTO loottable_entries
    (loottable_id, lootdrop_id, multiplier, probability, droplimit, mindrop, multiplier_min)
SELECT CASE loottable_id WHEN 14304 THEN @phase3_named ELSE @phase3_skullsmash END,
       lootdrop_id, multiplier, probability, droplimit, mindrop, multiplier_min
FROM loottable_entries
WHERE (loottable_id = 14304 AND @phase3_named IS NOT NULL)
   OR (loottable_id = 14306 AND @phase3_skullsmash IS NOT NULL)
ON DUPLICATE KEY UPDATE probability = VALUES(probability);

-- Blackheart, Rianit, and the Ferocious, Deadly, and Needletusk warboars.
UPDATE npc_types
SET loottable_id = @phase3_named
WHERE id IN (223083, 223084, 223096, 223108, 223109)
  AND loottable_id = 14304 AND @phase3_named IS NOT NULL;

UPDATE npc_types
SET loottable_id = @phase3_skullsmash
WHERE id = 223097 AND loottable_id = 14306 AND @phase3_skullsmash IS NOT NULL;

-- Match a typical existing gear item's effective chance on each table.
-- The separate rolls keep the original gear odds intact.
INSERT INTO lootdrop (name)
SELECT 'PQ Time Phase 3 Bonus'
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'PQ Time Phase 3 Bonus');
SET @phase3_bonus = (SELECT MIN(id) FROM lootdrop WHERE name = 'PQ Time Phase 3 Bonus');

INSERT INTO lootdrop (name)
SELECT 'PQ Time Phase 3 Bonus - Skullsmash'
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'PQ Time Phase 3 Bonus - Skullsmash');
SET @phase3_skullsmash_bonus = (SELECT MIN(id) FROM lootdrop WHERE name = 'PQ Time Phase 3 Bonus - Skullsmash');

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance)
VALUES
    (@phase3_bonus, 25989, 1, 0, 100 * 11 / 111),
    (@phase3_skullsmash_bonus, 25989, 1, 0, 11)
ON DUPLICATE KEY UPDATE chance = VALUES(chance);

INSERT INTO loottable_entries
    (loottable_id, lootdrop_id, multiplier, probability, droplimit, mindrop, multiplier_min)
SELECT DISTINCT n.loottable_id,
       CASE WHEN n.id = 223097 THEN @phase3_skullsmash_bonus ELSE @phase3_bonus END,
       1, CASE WHEN n.id = 223097 THEN 75 ELSE 15 END, 0, 0, 0
FROM npc_types n
WHERE (n.id IN (223083, 223084, 223096, 223108, 223109) AND n.loottable_id = @phase3_named)
   OR (n.id = 223097 AND n.loottable_id = @phase3_skullsmash)
ON DUPLICATE KEY UPDATE probability = VALUES(probability);
