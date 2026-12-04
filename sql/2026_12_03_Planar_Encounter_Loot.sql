-- Apply manually to the Project Quarm game database. Refresh loot and NPC
-- type caches or restart the affected zones before checking new spawns.
-- IDs for the new pools are assigned by the target database. Reapplying
-- uses the same named pools and primary keys.

INSERT INTO lootdrop (name)
SELECT 'PQ Xegony Event Mini Loot'
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'PQ Xegony Event Mini Loot');
SET @air_drop = (SELECT MIN(id) FROM lootdrop WHERE name = 'PQ Xegony Event Mini Loot');

INSERT INTO lootdrop (name)
SELECT 'PQ Rathe Council Earth Loot'
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'PQ Rathe Council Earth Loot');
SET @earth_drop = (SELECT MIN(id) FROM lootdrop WHERE name = 'PQ Rathe Council Earth Loot');

INSERT INTO lootdrop (name)
SELECT 'PQ Avatar of the Elements Essences'
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'PQ Avatar of the Elements Essences');
SET @essence_drop = (SELECT MIN(id) FROM lootdrop WHERE name = 'PQ Avatar of the Elements Essences');

INSERT INTO lootdrop (name)
SELECT 'PQ Plane of Air Featherwood Bow Staff'
WHERE NOT EXISTS (SELECT 1 FROM lootdrop WHERE name = 'PQ Plane of Air Featherwood Bow Staff');
SET @staff_drop = (SELECT MIN(id) FROM lootdrop WHERE name = 'PQ Plane of Air Featherwood Bow Staff');

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance)
VALUES
    (@air_drop, 2630, 1, 0, 100), -- Whispering Air Bangle
    (@air_drop, 9959, 1, 0, 100), -- Band of Swirling Air
    (@air_drop, 22889, 1, 0, 100), -- Heavy Bludgeoner
    (@air_drop, 10231, 1, 0, 100), -- Puremetal Band
    (@air_drop, 15871, 1, 0, 100), -- Woven Steel Sash
    (@air_drop, 9480, 1, 0, 100), -- Fine Hammered Faceguard
    (@air_drop, 15841, 1, 0, 100), -- Ensorcelled Metalcloth Cape
    (@air_drop, 20896, 1, 0, 100), -- Air Fetish
    (@air_drop, 27986, 1, 0, 100), -- Alabaster Hilted Wind Bow
    (@air_drop, 24587, 1, 0, 100), -- Ivory Hilted Cleaver
    (@air_drop, 27273, 1, 0, 100), -- Bulwark of Shimmering Steel
    (@air_drop, 24569, 1, 0, 100), -- Rune Stamped Blade
    (@earth_drop, 16154, 1, 0, 100), -- Girdle of Earthen Stability
    (@earth_drop, 19144, 1, 0, 100), -- Flowing Moss Mantle
    (@earth_drop, 20453, 1, 0, 100), -- Bone Sliver Ornament
    (@earth_drop, 20454, 1, 0, 100), -- Stone Etched Mallet
    (@earth_drop, 25983, 1, 0, 100), -- Stone Etched War Sword
    (@earth_drop, 8780, 1, 0, 100), -- Entropy Pendant
    (@earth_drop, 16637, 1, 0, 100), -- Leaf-jointed Cloak
    (@earth_drop, 27106, 1, 0, 100), -- Circular Crystalline Formation
    (@earth_drop, 3223, 1, 0, 100), -- Earring of Living Earth
    (@earth_drop, 15840, 1, 0, 100), -- Cloak of Flickering Flame
    (@earth_drop, 27290, 1, 0, 100), -- Aegis of the Earth
    (@earth_drop, 11096, 1, 0, 100), -- Clay Bracers of the Golem
    (@earth_drop, 11103, 1, 0, 100), -- Bracers of Earthen Energy
    (@earth_drop, 11054, 1, 0, 100), -- Wristband of the Rathe
    (@essence_drop, 16263, 1, 0, 100), -- Essence of Wind
    (@essence_drop, 16262, 1, 0, 100), -- Essence of Fire
    (@essence_drop, 32111, 1, 0, 100), -- Essence of Earth
    (@essence_drop, 16265, 1, 0, 100), -- Essence of Water
    (@staff_drop, 30194, 1, 0, 100) -- Featherwood Bow Staff
ON DUPLICATE KEY UPDATE chance = VALUES(chance);

-- Six named event minis share a base table with ordinary adds. Copy existing
-- loot and cash into a separate parent to avoid giving those adds the pool.
INSERT INTO loottable
    (name, mincash, maxcash, avgcoin, done, min_expansion, max_expansion,
     content_flags, content_flags_disabled)
SELECT 'PQ Xegony Event Named Minis', base.mincash, base.maxcash, base.avgcoin,
       base.done, base.min_expansion, base.max_expansion, base.content_flags,
       base.content_flags_disabled
FROM loottable base
WHERE base.id = 97054
  AND NOT EXISTS (SELECT 1 FROM loottable WHERE name = 'PQ Xegony Event Named Minis');
SET @air_table = (SELECT MIN(id) FROM loottable WHERE name = 'PQ Xegony Event Named Minis');

INSERT INTO loottable_entries
    (loottable_id, lootdrop_id, multiplier, probability, droplimit, mindrop, multiplier_min)
SELECT @air_table, lootdrop_id, multiplier, probability, droplimit, mindrop, multiplier_min
FROM loottable_entries
WHERE loottable_id = 97054
  AND @air_table IS NOT NULL
  AND lootdrop_id NOT IN (@air_drop, @staff_drop)
ON DUPLICATE KEY UPDATE probability = VALUES(probability);

UPDATE npc_types
SET loottable_id = @air_table
WHERE id IN (215005, 215403, 215404, 215405, 215407, 215408)
  AND loottable_id = 97054 AND @air_table IS NOT NULL;

-- Muzlakh already points to 102015. Provide its parent row when missing.
INSERT INTO loottable (id, name)
SELECT 102015, 'Muzlakh the Chosen'
WHERE EXISTS (SELECT 1 FROM npc_types WHERE id = 215053 AND loottable_id = 102015)
  AND NOT EXISTS (SELECT 1 FROM loottable WHERE id = 102015);

INSERT INTO loottable (name)
SELECT 'PQ Rathe Councilmen'
WHERE NOT EXISTS (SELECT 1 FROM loottable WHERE name = 'PQ Rathe Councilmen');
SET @earth_table = (SELECT MIN(id) FROM loottable WHERE name = 'PQ Rathe Councilmen');

UPDATE npc_types
SET loottable_id = @earth_table
WHERE id IN (222003, 222039) AND loottable_id = 0;

-- One item per successful bonus roll. The same Councilman NPC types are
-- used by all 12 spawnpoints.
INSERT INTO loottable_entries
    (loottable_id, lootdrop_id, multiplier, probability, droplimit, mindrop, multiplier_min)
SELECT DISTINCT n.loottable_id, @air_drop, 1, 25, 1, 1, 0
FROM npc_types n
WHERE (n.id IN (215005, 215403, 215404, 215405, 215407, 215408) AND n.loottable_id = @air_table)
   OR (n.id = 215053 AND n.loottable_id = 102015)
UNION ALL
SELECT DISTINCT n.loottable_id, @earth_drop, 1, 25, 1, 1, 0
FROM npc_types n
WHERE n.id IN (222003, 222039) AND n.loottable_id = @earth_table
UNION ALL
SELECT n.loottable_id, @essence_drop, 1, 100, 1, 1, 0
FROM npc_types n
WHERE n.id = 223134 AND n.loottable_id = 97078
ON DUPLICATE KEY UPDATE probability = VALUES(probability);

-- The Stormriders already have their own roll for the staff.
UPDATE lootdrop_entries
SET chance = 12
WHERE lootdrop_id = 115541 AND item_id = 30194 AND chance = 10;

-- Match the Plane of Air tables checked in the game data. The named minis
-- inherit the same staff roll after their table is split from the adds.
INSERT INTO loottable_entries
    (loottable_id, lootdrop_id, multiplier, probability, droplimit, mindrop, multiplier_min)
SELECT lt.id, @staff_drop, 1, 12, 1, 1, 0
FROM loottable lt
WHERE lt.id IN (
    3219, 3244, 4250, 6115, 6116, 6119, 6164, 6266, 6513, 6635, 6918,
    7026, 7028, 7055, 87580, 87582, 89958, 97051, 97052, 97054, 97055,
    97057, 102015, @air_table
)
ON DUPLICATE KEY UPDATE probability = VALUES(probability);

-- Rallos Zek the Warlord draws twice from this weighted table. With the
-- five other items at 16.666 weight each, 35 weight gives about a 50% chance
-- of at least one Blade of War per kill, up from about 31%.
UPDATE lootdrop_entries d
JOIN loottable_entries l ON l.lootdrop_id = d.lootdrop_id
JOIN npc_types n ON n.loottable_id = l.loottable_id
SET d.chance = 35
WHERE n.id = 214312 AND l.loottable_id = 14412 AND l.lootdrop_id = 22974
  AND d.item_id = 25989 AND d.chance BETWEEN 16.66 AND 16.67;

-- Confirm the exact NPC assignments and one-item bonus rolls.
SELECT n.id, n.name, n.loottable_id, l.lootdrop_id, l.probability, l.droplimit, l.mindrop
FROM npc_types n
JOIN loottable_entries l ON l.loottable_id = n.loottable_id
WHERE n.id IN (215005, 215053, 215403, 215404, 215405, 215407, 215408, 222003, 222039, 223134)
  AND l.lootdrop_id IN (@air_drop, @earth_drop, @essence_drop)
ORDER BY n.id;
