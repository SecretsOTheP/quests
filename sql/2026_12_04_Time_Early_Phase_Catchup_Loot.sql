-- Apply manually after PR #196, specifically 2026_12_03_Time_Phase_3_Loot.sql.
-- Each target receives one class catch-up roll and one thematic roll. Existing
-- loot and cash are copied to dedicated tables, including any standalone roll.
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

-- Add a 25% chance for one item from a themed pool on each eligible P1-P3
-- boss. Each of the four P1 elemental bosses also receives a separate 25%
-- Elemental armor mold/pattern roll. Shadows still clear their full item list.
CREATE TEMPORARY TABLE jan_time_theme_pool (
    pool_id TINYINT UNSIGNED PRIMARY KEY,
    drop_name VARCHAR(100) NOT NULL,
    lootdrop_id INT UNSIGNED
);
INSERT INTO jan_time_theme_pool (pool_id, drop_name) VALUES
    (1, 'PQ Jan Time Theme - Water'),
    (2, 'PQ Jan Time Theme - Earth'),
    (3, 'PQ Jan Time Theme - Fire'),
    (4, 'PQ Jan Time Theme - Undead Ring'),
    (5, 'PQ Jan Time Theme - Rallos'),
    (6, 'PQ Jan Time Theme - Bertoxxulous'),
    (7, 'PQ Jan Time Theme - Cazic'),
    (8, 'PQ Jan Time Theme - Innoruuk'),
    (9, 'PQ Jan Time Theme - Terris'),
    (10, 'PQ Jan Time Theme - Saryrn'),
    (11, 'PQ Xegony Event Mini Loot'),
    (12, 'PQ Jan Time Theme - Elemental Armor');

CREATE TEMPORARY TABLE jan_time_theme_source (
    pool_id TINYINT UNSIGNED NOT NULL,
    zone_short_name VARCHAR(32) NOT NULL,
    source_name VARCHAR(80) NOT NULL,
    PRIMARY KEY (pool_id, zone_short_name, source_name)
);
INSERT INTO jan_time_theme_source (pool_id, zone_short_name, source_name) VALUES
    (1, 'powater', 'Krziik the Mighty'),
    (1, 'powater', 'Hydrotha'),
    (2, 'poearthb', 'Warlord Gintolaken'),
    (2, 'poearthb', 'Avatar of Earth'),
    (3, 'pofire', 'Blazzax the Omnifiend'),
    (3, 'pofire', 'Pyronis'),
    (3, 'pofire', 'Magmaton'),
    (3, 'pofire', 'Quavonis Firetail'),
    (4, 'codecay', 'Bertoxxulous'),
    (4, 'potorment', 'Saryrn'),
    (4, 'nightmareb', 'Terris Thule'),
    (4, 'potactics', 'Rallos Zek the Warlord'),
    (4, 'hohonorb', 'Mithaniel Marr'),
    (5, 'potactics', 'Rallos Zek the Warlord'),
    (6, 'codecay', 'Bertoxxulous'),
    (7, 'fearplane', 'Cazic Thule'),
    (8, 'hateplane', 'Innoruuk'),
    (9, 'nightmareb', 'Terris Thule'),
    (10, 'potorment', 'Saryrn');

-- Require every named source to resolve before attaching the thematic rolls.
CREATE TEMPORARY TABLE jan_time_theme_sources_required (
    ok TINYINT NOT NULL,
    CONSTRAINT jan_time_theme_sources_exist CHECK (ok = 1)
);
INSERT INTO jan_time_theme_sources_required
SELECT COUNT(*) = 19
FROM jan_time_theme_source s
JOIN zone z ON z.short_name = s.zone_short_name
WHERE EXISTS (
    SELECT 1
    FROM npc_types n
    WHERE LOWER(REPLACE(REPLACE(n.name, '_', ' '), '#', '')) = LOWER(s.source_name)
      AND n.loottable_id > 0
      AND EXISTS (
          SELECT 1
          FROM spawn2 sp
          JOIN spawnentry se ON se.spawngroupID = sp.spawngroupID
          WHERE sp.zone = z.short_name AND se.npcID = n.id
      )
);

-- Reuse the Xegony-mini pool added by PR #196; all other thematic pools are
-- built from the existing loot on the named source mobs above. Each item is
-- weighted equally within its pool. Blade of War stays exclusive to its own
-- separate 10.5% Phase 3 roll.
CREATE TEMPORARY TABLE jan_time_theme_item (
    pool_id TINYINT UNSIGNED NOT NULL,
    item_id INT UNSIGNED NOT NULL,
    PRIMARY KEY (pool_id, item_id)
);
INSERT IGNORE INTO jan_time_theme_item (pool_id, item_id)
SELECT s.pool_id, de.item_id
FROM jan_time_theme_source s
JOIN zone z ON z.short_name = s.zone_short_name
JOIN npc_types n
  ON LOWER(REPLACE(REPLACE(n.name, '_', ' '), '#', '')) = LOWER(s.source_name)
JOIN loottable_entries le ON le.loottable_id = n.loottable_id
JOIN lootdrop_entries de ON de.lootdrop_id = le.lootdrop_id
JOIN items i ON i.id = de.item_id
WHERE n.loottable_id > 0
  AND de.item_id <> 25989 -- Blade of War remains on its separate 10.5% P3 roll.
  AND EXISTS (
      SELECT 1
      FROM spawn2 sp
      JOIN spawnentry se ON se.spawngroupID = sp.spawngroupID
      WHERE sp.zone = z.short_name AND se.npcID = n.id
  );

-- Elemental armor molds and patterns, selected as one item per success.
INSERT IGNORE INTO jan_time_theme_item (pool_id, item_id) VALUES
    (12, 16362), (12, 16364), (12, 16365), (12, 16366), (12, 16367),
    (12, 16368), (12, 16369), (12, 16370), (12, 16371), (12, 16372),
    (12, 16373), (12, 16374), (12, 16376), (12, 16378), (12, 16379),
    (12, 16380), (12, 16381), (12, 16382), (12, 16383), (12, 16385),
    (12, 16386), (12, 16387), (12, 16388), (12, 16389);

-- Ensure every pool contains items and every target exists before attaching rolls.
CREATE TEMPORARY TABLE jan_time_theme_required (
    ok TINYINT NOT NULL,
    CONSTRAINT jan_time_theme_ready CHECK (ok = 1)
);
INSERT INTO jan_time_theme_required
SELECT COUNT(DISTINCT pool_id) = 10
FROM jan_time_theme_item
WHERE pool_id BETWEEN 1 AND 10;
INSERT INTO jan_time_theme_required
SELECT COUNT(DISTINCT t.item_id) = 24
FROM jan_time_theme_item t
JOIN items i ON i.id = t.item_id
WHERE t.pool_id = 12;
INSERT INTO jan_time_theme_required
SELECT COUNT(*) = 1
FROM lootdrop
WHERE name = 'PQ Xegony Event Mini Loot';

INSERT INTO lootdrop (name)
SELECT p.drop_name
FROM jan_time_theme_pool p
LEFT JOIN lootdrop d ON d.name = p.drop_name
WHERE p.pool_id <> 11 AND d.id IS NULL;

UPDATE jan_time_theme_pool p
JOIN lootdrop d ON d.name = p.drop_name
SET p.lootdrop_id = d.id;

INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance)
SELECT p.lootdrop_id, i.item_id, 1, 0, 100
FROM jan_time_theme_item i
JOIN jan_time_theme_pool p ON p.pool_id = i.pool_id
WHERE p.pool_id <> 11
ON DUPLICATE KEY UPDATE chance = VALUES(chance);

CREATE TEMPORARY TABLE jan_time_theme_boss (
    npc_id INT UNSIGNED NOT NULL,
    pool_id TINYINT UNSIGNED NOT NULL,
    PRIMARY KEY (npc_id, pool_id)
);
INSERT INTO jan_time_theme_boss (npc_id, pool_id) VALUES
    (223037, 1), -- Anar of Water: Krziik/Hydrotha loot
    (223032, 2), -- Terlok of Earth: Gintolaken/Avatar of Earth loot
    (223018, 3), -- Kazrok of Fire: named fire loot
    (223029, 4), -- Rythor of the Undead: Bert/Saryrn/Terris/Zek/Mith Marr loot
    (223044, 11), -- Neimon of Air: Xegony event mini loot
    (223075, 11), -- Windshapen Warlord: Xegony event mini loot
    (223072, 2), -- Earthen Overseer: Gintolaken/Avatar of Earth loot
    (223074, 10), -- War Shapen Emissary: Saryrn loot
    (223073, 10), -- Gutripping War Beast: Saryrn loot
    (223076, 9), -- Ralthos Enrok: Terris loot
    (223084, 5), (223083, 5), -- P3 wave 1: Rallos/Zek loot
    (223090, 6), (223091, 6), -- P3 wave 2: Bertoxxulous loot
    (223096, 5), (223097, 5), -- P3 wave 3: Rallos/Zek loot
    (223101, 7), (223105, 7), -- P3 wave 4: Cazic loot
    (223109, 5), (223108, 5), -- P3 wave 5: Rallos/Zek loot
    (223115, 8), (223116, 8), -- P3 wave 6: Innoruuk loot
    (223124, 9), (223123, 9), -- P3 wave 7: Terris loot
    (223132, 10), (223131, 10); -- P3 wave 8: Saryrn loot

-- P1 elemental bosses also receive one separate Elemental armor roll.
INSERT INTO jan_time_theme_boss (npc_id, pool_id) VALUES
    (223037, 12), (223032, 12), (223018, 12), (223044, 12);

INSERT INTO jan_time_theme_required
SELECT COUNT(*) = 30
FROM jan_time_theme_boss b
JOIN jan_time_boss base ON base.npc_id = b.npc_id;

INSERT INTO loottable_entries
    (loottable_id, lootdrop_id, multiplier, probability, droplimit, mindrop, multiplier_min)
SELECT base.bonus_table_id, p.lootdrop_id, 1, 25, 1, 1, 0
FROM jan_time_theme_boss b
JOIN jan_time_boss base ON base.npc_id = b.npc_id
JOIN jan_time_theme_pool p ON p.pool_id = b.pool_id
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

DROP TEMPORARY TABLE jan_time_theme_required, jan_time_theme_boss,
    jan_time_theme_item, jan_time_theme_source, jan_time_theme_sources_required,
    jan_time_theme_pool, jan_time_required, jan_time_boss, jan_time_item, jan_time_pool;
