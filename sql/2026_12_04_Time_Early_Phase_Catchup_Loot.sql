-- Apply manually after PR #196, specifically 2026_12_03_Time_Phase_3_Loot.sql.
-- Each target receives one additional roll. Existing loot and cash are copied
-- to dedicated tables, including any standalone roll already attached to it.
-- Encounter scripts still clear the entire loot list from a spawned shadow.
CREATE TEMPORARY TABLE jan_time_pool (
    pool_id TINYINT UNSIGNED PRIMARY KEY,
    drop_name VARCHAR(80) NOT NULL,
    lootdrop_id INT UNSIGNED
);
INSERT INTO jan_time_pool (pool_id, drop_name) VALUES
    (1, 'PQ Jan Time Catch-up - Priest'),
    (2, 'PQ Jan Time Catch-up - Caster'),
    (3, 'PQ Jan Time Catch-up - Tank'),
    (4, 'PQ Jan Time Catch-up - Pure Melee'),
    (5, 'PQ Jan Time Catch-up - Hybrid');

CREATE TEMPORARY TABLE jan_time_item (
    item_id INT PRIMARY KEY,
    pool_id TINYINT UNSIGNED NOT NULL
);
INSERT INTO jan_time_item (pool_id, item_id) VALUES
    (1, 26867), -- War Disciple's Focus
    (1, 24576), -- Blade of the Tempest
    (1, 21893), -- Torch of Lxvanvom
    (2, 26897), -- Staff of Swiftness
    (2, 26748), -- Wand of the Firestorm
    (2, 27407), -- Orb of Infinite Terror
    (2, 29198), -- Amulet of the Rain
    (3, 13680), -- Mantle of the Accused
    (3, 6512), -- Crystallized Rain
    (3, 13690), -- Puresteel Mantle
    (4, 27991), -- Tormented Flute
    (4, 24647), -- Dart of Immobility
    (4, 25220), -- Rune Etched Bamboo Bo
    (5, 26739), -- Battle Fists
    (5, 27989), -- Warmaster's Recurved Longbow
    (5, 24696); -- Dirk of the Ravaging Wind

CREATE TEMPORARY TABLE jan_time_boss (
    npc_id INT PRIMARY KEY,
    probability TINYINT UNSIGNED NOT NULL,
    pool_id TINYINT UNSIGNED NOT NULL,
    original_table_id INT UNSIGNED,
    bonus_table_id INT UNSIGNED
);
INSERT INTO jan_time_boss (npc_id, probability, pool_id) VALUES
    (223018, 8, 2), -- Kazrok of Fire
    (223029, 8, 4), -- Rythor of the Undead
    (223032, 8, 3), -- Terlok of Earth
    (223037, 8, 1), -- Anar of Water
    (223044, 8, 5), -- Neimon of Air
    (223072, 12, 4), -- Earthen Overseer
    (223073, 12, 5), -- Gutripping War Beast
    (223074, 12, 3), -- War Shapen Emissary
    (223075, 12, 2), -- Windshapen Warlord of Air
    (223076, 12, 1), -- Ralthos Enrok
    (223083, 15, 3), -- Deathbringer Blackheart
    (223084, 15, 4), -- A Ferocious Warboar
    (223090, 15, 2), -- Xeroan Xi'Geruonask
    (223091, 15, 1), -- Kraksmaal Fir'Dethsin
    (223096, 15, 5), -- A Deadly Warboar
    (223097, 15, 3), -- Deathbringer Skullsmash
    (223101, 15, 2), -- Herlsoakian
    (223105, 15, 4), -- Sinrunal Gorgedreal
    (223108, 15, 5), -- A Needletusk Warboar
    (223109, 15, 3), -- Deathbringer Rianit
    (223115, 15, 2), -- Xerskel Gerodnsal
    (223116, 15, 1), -- Dersool Fal'Giersnaol
    (223123, 15, 1), -- Dark Knight of Terris
    (223124, 15, 4), -- Undead Squad Leader
    (223131, 15, 2), -- Dreamwarp
    (223132, 15, 5); -- Champion of Torment

-- Reject a database with missing source loot tables or missing items.
CREATE TEMPORARY TABLE jan_time_required (ok TINYINT NOT NULL CHECK (ok = 1));
INSERT INTO jan_time_required
SELECT COUNT(*) = 26
FROM jan_time_boss b
JOIN npc_types n ON n.id = b.npc_id
JOIN loottable t ON t.id = n.loottable_id;
INSERT INTO jan_time_required
SELECT COUNT(*) = 16
FROM jan_time_item j
JOIN items i ON i.id = j.item_id;

-- This patch reassigns the NPCs to cloned tables. Run the preceding Phase 3
-- patch first so its existing bonus rolls are among the rows copied.
CREATE TEMPORARY TABLE jan_time_pr196_required (
    ok TINYINT NOT NULL,
    CONSTRAINT apply_phase3_loot_from_pr_196_first CHECK (ok = 1)
);
INSERT INTO jan_time_pr196_required
SELECT COUNT(*) = 6 AND COUNT(DISTINCT n.id) = 6
FROM npc_types n
JOIN loottable_entries e ON e.loottable_id = n.loottable_id
JOIN lootdrop d ON d.id = e.lootdrop_id
JOIN lootdrop_entries i ON i.lootdrop_id = d.id
WHERE n.id IN (223083, 223084, 223096, 223097, 223108, 223109)
  AND d.name IN ('PQ Time Phase 3 Bonus', 'PQ Time Phase 3 Bonus - Skullsmash')
  AND i.item_id = 25989
  AND e.probability = 100
  AND e.multiplier = 1
  AND e.multiplier_min = 0
  AND e.droplimit = 0
  AND e.mindrop = 0
  AND i.chance = 10.5
  AND i.multiplier = 1;
DROP TEMPORARY TABLE jan_time_pr196_required;

INSERT INTO lootdrop (name)
SELECT p.drop_name
FROM jan_time_pool p
LEFT JOIN lootdrop d ON d.name = p.drop_name
WHERE d.id IS NULL;

UPDATE jan_time_pool p
JOIN lootdrop d ON d.name = p.drop_name
SET p.lootdrop_id = d.id;

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance)
SELECT p.lootdrop_id, i.item_id, 1, 0, 100
FROM jan_time_item i
JOIN jan_time_pool p ON p.pool_id = i.pool_id
ON DUPLICATE KEY UPDATE chance = VALUES(chance);

-- Remove the retired entry only from the catch-up tank pool on reapply.
DELETE e
FROM lootdrop_entries e
JOIN jan_time_pool p ON p.lootdrop_id = e.lootdrop_id
WHERE p.pool_id = 3 AND e.item_id = 21345;

UPDATE jan_time_boss b
JOIN npc_types n ON n.id = b.npc_id
SET b.original_table_id = n.loottable_id;

INSERT INTO loottable
    (name, mincash, maxcash, avgcoin, done, min_expansion, max_expansion,
     content_flags, content_flags_disabled)
SELECT CONCAT('PQ Jan Time Catch-up NPC ', b.npc_id), t.mincash, t.maxcash,
       t.avgcoin, t.done, t.min_expansion, t.max_expansion, t.content_flags,
       t.content_flags_disabled
FROM jan_time_boss b
JOIN loottable t ON t.id = b.original_table_id
LEFT JOIN loottable new_table ON new_table.name = CONCAT('PQ Jan Time Catch-up NPC ', b.npc_id)
WHERE new_table.id IS NULL;

UPDATE jan_time_boss b
JOIN loottable t ON t.name = CONCAT('PQ Jan Time Catch-up NPC ', b.npc_id)
SET b.bonus_table_id = t.id;

INSERT INTO loottable_entries
    (loottable_id, lootdrop_id, multiplier, probability, droplimit, mindrop, multiplier_min)
SELECT b.bonus_table_id, e.lootdrop_id, e.multiplier, e.probability,
       e.droplimit, e.mindrop, e.multiplier_min
FROM jan_time_boss b
JOIN loottable_entries e ON e.loottable_id = b.original_table_id
WHERE b.original_table_id <> b.bonus_table_id
ON DUPLICATE KEY UPDATE multiplier = VALUES(multiplier),
                        probability = VALUES(probability),
                        droplimit = VALUES(droplimit),
                        mindrop = VALUES(mindrop),
                        multiplier_min = VALUES(multiplier_min);

INSERT INTO loottable_entries
    (loottable_id, lootdrop_id, multiplier, probability, droplimit, mindrop, multiplier_min)
SELECT b.bonus_table_id, p.lootdrop_id, 1, b.probability, 1, 1, 0
FROM jan_time_boss b
JOIN jan_time_pool p ON p.pool_id = b.pool_id
ON DUPLICATE KEY UPDATE multiplier = VALUES(multiplier),
                        probability = VALUES(probability),
                        droplimit = VALUES(droplimit),
                        mindrop = VALUES(mindrop),
                        multiplier_min = VALUES(multiplier_min);

-- Switch the NPCs only after the cloned tables have their entries.
UPDATE npc_types n
JOIN jan_time_boss b ON b.npc_id = n.id
SET n.loottable_id = b.bonus_table_id
WHERE n.loottable_id = b.original_table_id;

DROP TEMPORARY TABLE jan_time_required, jan_time_boss, jan_time_item, jan_time_pool;
