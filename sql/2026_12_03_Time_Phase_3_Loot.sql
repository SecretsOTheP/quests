-- Apply manually after 2026_12_03_Planar_Encounter_Loot.sql.
-- The named wave mobs on table 14304 share it with three warboars.
-- Copy the original loot and cash before adding the new roll to the named NPCs.
INSERT INTO loottable
    (name, mincash, maxcash, avgcoin, done, min_expansion, max_expansion,
     content_flags, content_flags_disabled)
SELECT 'PQ Time Phase 3 Named', b.mincash, b.maxcash, b.avgcoin, b.done,
       b.min_expansion, b.max_expansion, b.content_flags, b.content_flags_disabled
FROM loottable b
WHERE b.id = 14304
  AND NOT EXISTS (SELECT 1 FROM loottable WHERE name = 'PQ Time Phase 3 Named');

SET @phase3_named = (SELECT MIN(id) FROM loottable WHERE name = 'PQ Time Phase 3 Named');

INSERT INTO loottable_entries
    (loottable_id, lootdrop_id, multiplier, probability, droplimit, mindrop, multiplier_min)
SELECT @phase3_named, lootdrop_id, multiplier, probability, droplimit, mindrop, multiplier_min
FROM loottable_entries
WHERE loottable_id = 14304 AND @phase3_named IS NOT NULL
ON DUPLICATE KEY UPDATE probability = VALUES(probability);

UPDATE npc_types
SET loottable_id = @phase3_named
WHERE id IN (223083, 223090, 223091, 223101, 223105, 223109, 223115, 223116,
             223123, 223131, 223132)
  AND loottable_id = 14304 AND @phase3_named IS NOT NULL;

-- Match one typical existing gear item on each parent table, using
-- independent rolls so the Blade does not replace any existing item.
INSERT INTO lootdrop (name)
SELECT 'PQ Time Phase 3 Bonus'
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'PQ Time Phase 3 Bonus');
SET @phase3_bonus = (SELECT MIN(id) FROM lootdrop WHERE name = 'PQ Time Phase 3 Bonus');

INSERT INTO lootdrop (name)
SELECT 'PQ Time Phase 3 Bonus - Lieutenants'
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'PQ Time Phase 3 Bonus - Lieutenants');
SET @phase3_lieutenants = (SELECT MIN(id) FROM lootdrop WHERE name = 'PQ Time Phase 3 Bonus - Lieutenants');

INSERT INTO lootdrop (name)
SELECT 'PQ Time Phase 3 Bonus - Final'
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'PQ Time Phase 3 Bonus - Final');
SET @phase3_final = (SELECT MIN(id) FROM lootdrop WHERE name = 'PQ Time Phase 3 Bonus - Final');

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance)
VALUES
    (@phase3_bonus, 25989, 1, 0, 100 * 11 / 111),
    (@phase3_lieutenants, 25989, 1, 0, 11),
    (@phase3_final, 25989, 1, 0, 100 / 7)
ON DUPLICATE KEY UPDATE chance = VALUES(chance);

-- Remove the earlier uniform roll if it was already applied on test.
DELETE FROM loottable_entries
WHERE loottable_id IN (14306, 97078) AND lootdrop_id = @phase3_bonus;

INSERT INTO loottable_entries
    (loottable_id, lootdrop_id, multiplier, probability, droplimit, mindrop, multiplier_min)
SELECT DISTINCT n.loottable_id,
       CASE n.loottable_id
           WHEN 14306 THEN @phase3_lieutenants
           WHEN 97078 THEN @phase3_final
           ELSE @phase3_bonus
       END,
       1,
       CASE n.loottable_id WHEN 14306 THEN 75 WHEN 97078 THEN 100 ELSE 15 END,
       0, 0, 0
FROM npc_types n
JOIN loottable lt ON lt.id = n.loottable_id
WHERE (n.id IN (223083, 223090, 223091, 223101, 223105, 223109, 223115, 223116,
                223123, 223131, 223132) AND n.loottable_id = @phase3_named)
   OR (n.id IN (223097, 223124) AND n.loottable_id = 14306)
   OR (n.id IN (223133, 223134) AND n.loottable_id = 97078)
ON DUPLICATE KEY UPDATE probability = VALUES(probability),
                        droplimit = VALUES(droplimit),
                        mindrop = VALUES(mindrop);
