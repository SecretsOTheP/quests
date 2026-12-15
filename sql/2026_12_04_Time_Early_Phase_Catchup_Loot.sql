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

-- Add one independent 25% thematic roll per eligible P1-P3 boss. The four
-- P1 elemental bosses and all five P2 bosses also get an independent 25%
-- Elemental armor roll. Each successful bonus roll awards one item.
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
    (5, 'PQ Jan Time Theme - Tier 3 Zek'),
    (6, 'PQ Jan Time Theme - Torch of Lxvanvom'),
    (7, 'PQ Jan Time Theme - Mystical Arbitor'),
    (9, 'PQ Jan Time Theme - Terris'),
    (10, 'PQ Jan Time Theme - Saryrn'),
    (11, 'PQ Xegony Event Mini Loot'),
    (12, 'PQ Jan Time Theme - Elemental Armor');

-- List the bonus equipment explicitly so changes to source NPC tables
-- cannot add spell drops, gems, tradeskill materials, or quest items here.
-- The Xegony event mini pool is shared with the companion loot patch.
CREATE TEMPORARY TABLE jan_time_theme_item (
    pool_id TINYINT UNSIGNED NOT NULL,
    item_id INT UNSIGNED NOT NULL,
    PRIMARY KEY (pool_id, item_id)
);

-- Anar's pool is the equipment from the four Water minis. Armor molds
-- and patterns are handled by the separate Elemental armor roll below.
INSERT INTO jan_time_theme_item (pool_id, item_id) VALUES
    (1, 24774), -- Algae Covered Stiletto (Ofossaa the Enlightened)
    (1, 27272), -- Intricately Etched Seashell (Ofossaa the Enlightened)
    (1, 22990), -- Gem Encrusted Axe (Krziik the Mighty)
    (1, 10945), -- Ring of Algae (Grioihin the Wise)
    (1, 16605), -- Seaweed Woven Leggings (Grioihin the Wise)
    (1, 27994), -- Lute of the Flowing Waters (Grioihin the Wise)
    (1, 9488),  -- Abalone Engraved Tribal Mask (Hydrotha)
    (1, 10654); -- Moss Encrusted Band (Hydrotha)

-- Earthen Overseer: Warlord Gintolaken and Avatar of Earth.
INSERT INTO jan_time_theme_item (pool_id, item_id) VALUES
    (2, 16158), -- Bands of Earthen Energy
    (2, 15002), -- Chestguard of Enchanted Marble
    (2, 20621), -- Earthen Bile
    (2, 24879), -- Earthspined Staff
    (2, 11402), -- Leaf-twined Guards
    (2, 24695), -- Reinforced Mephit Talon
    (2, 10137), -- Ring of Flowing Stones
    (2, 24585); -- Sword of Primordial Power

-- Kazrok of Fire: Blazzax, Pyronis, Magmaton, and Quavonis.
INSERT INTO jan_time_theme_item (pool_id, item_id) VALUES
    (3, 20507), -- Blackflame Sphere
    (3, 15814), -- Cape of Flames
    (3, 12082), -- Cloak of Combustion
    (3, 7767); -- Necklace of Reflected Flames

-- Rythor of the Undead: Bertoxxulous, Saryrn, Terris, Rallos, and Mithaniel Marr.
INSERT INTO jan_time_theme_item (pool_id, item_id) VALUES
    (4, 7770), -- Black Collar of Boundless Might
    (4, 24576), -- Blade of the Tempest
    (4, 19082), -- Boots of the Warmaster
    (4, 27815), -- Bow of Contortion
    (4, 15806), -- Cape Embroidered with Runes
    (4, 10127), -- Carved Bone Ring
    (4, 10241), -- Circle of Rotting Flesh
    (4, 15804), -- Cloak of the Wrulons
    (4, 24647), -- Dart of Immobility
    (4, 19079), -- Decayed Shoes of the Plaguebringer
    (4, 15844), -- Fearsome Midnight Cloak
    (4, 8773), -- Gemstone Choker
    (4, 26087), -- Greatstaff of Misery
    (4, 9485), -- Grimfaced Visor
    (4, 11019), -- Indigo Snake Bracelet
    (4, 9463), -- Knucklebone Beaded Veil
    (4, 4118), -- Miserable Bauble
    (4, 27407), -- Orb of Infinite Terror
    (4, 9469), -- Radiant Mask of the Disease Lord
    (4, 9436), -- Red Eyed Mask of Rage
    (4, 13684), -- Sable Lined Mantle
    (4, 20623), -- Signet of the Advisor
    (4, 26865), -- Symbol of the Plaguebringer
    (4, 21866), -- The Rotting Fist
    (4, 22982), -- Twin-blade of Sorrow
    (4, 15843), -- Unadorned Cloak of Battle
    (4, 15873), -- Valiant Belt of Fallen Heroes
    (4, 5975); -- War Charm of Crossed Blades

-- Phase 3 waves 1, 3, and 5: Rallos Zek the Warlord, Tallon Zek, and Vallon Zek.
INSERT INTO jan_time_theme_item (pool_id, item_id) VALUES
    (5, 26739), -- Battle Fists
    (5, 7770), -- Black Collar of Boundless Might
    (5, 19082), -- Boots of the Warmaster
    (5, 22907), -- Furious Hammer of Zek
    (5, 15872), -- Girdle of the Tactician
    (5, 9485), -- Grimfaced Visor
    (5, 22879), -- Obsidian Scimitar of War
    (5, 7768), -- Pendant of the Triumphant Victor
    (5, 9436), -- Red Eyed Mask of Rage
    (5, 25228), -- Resplendent War Maul
    (5, 5797), -- Tallon's War Charm
    (5, 7771), -- Veteran's Battle Charm
    (5, 9483), -- Visor of Endless Sight
    (5, 5975), -- War Charm of Crossed Blades
    (5, 27989); -- Warmaster's Recurved Longbow

-- Terlok of Earth: A Mystical Arbitor of Earth.
INSERT INTO jan_time_theme_item (pool_id, item_id) VALUES
    (7, 27290), -- Aegis of the Earth
    (7, 15840), -- Cloak of Flickering Flame
    (7, 3223); -- Earring of Living Earth

-- Ralthos Enrok: Terris Thule.
INSERT INTO jan_time_theme_item (pool_id, item_id) VALUES
    (9, 10127), -- Carved Bone Ring
    (9, 15844), -- Fearsome Midnight Cloak
    (9, 11019), -- Indigo Snake Bracelet
    (9, 9463), -- Knucklebone Beaded Veil
    (9, 13684); -- Sable Lined Mantle

-- War Shapen Emissary and Gutripping War Beast: Saryrn.
INSERT INTO jan_time_theme_item (pool_id, item_id) VALUES
    (10, 15806), -- Cape Embroidered with Runes
    (10, 26087), -- Greatstaff of Misery
    (10, 4118), -- Miserable Bauble
    (10, 27407), -- Orb of Infinite Terror
    (10, 22982), -- Twin-blade of Sorrow
    (10, 15843); -- Unadorned Cloak of Battle

-- Wave 2 has a dedicated roll for the Torch of Lxvanvom.
INSERT INTO jan_time_theme_item (pool_id, item_id) VALUES (6, 21893);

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
SELECT COUNT(*) > 0 AND COUNT(*) = COUNT(i.id)
FROM jan_time_theme_item t
LEFT JOIN items i ON i.id = t.item_id AND i.slots <> 0 AND i.itemtype <> 27
WHERE t.pool_id <> 12;
INSERT INTO jan_time_theme_required
SELECT COUNT(DISTINCT t.item_id) = 24
FROM jan_time_theme_item t
JOIN items i ON i.id = t.item_id
WHERE t.pool_id = 12;
INSERT INTO jan_time_theme_required
SELECT COUNT(*) = 12 AND COUNT(*) = COUNT(i.id)
FROM lootdrop d
JOIN lootdrop_entries e ON e.lootdrop_id = d.id
LEFT JOIN items i ON i.id = e.item_id AND i.slots <> 0 AND i.itemtype <> 27
WHERE d.name = 'PQ Xegony Event Mini Loot';

INSERT INTO lootdrop (name)
SELECT p.drop_name
FROM jan_time_theme_pool p
LEFT JOIN lootdrop d ON d.name = p.drop_name
WHERE p.pool_id <> 11 AND d.id IS NULL;

UPDATE jan_time_theme_pool p
JOIN lootdrop d ON d.name = p.drop_name
SET p.lootdrop_id = d.id;

-- Remove retired items from the Time gear pools when reapplying.
DELETE e
FROM lootdrop_entries e
JOIN jan_time_theme_pool p ON p.lootdrop_id = e.lootdrop_id
LEFT JOIN jan_time_theme_item i ON i.pool_id = p.pool_id AND i.item_id = e.item_id
WHERE p.pool_id NOT IN (11, 12) AND i.item_id IS NULL;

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
    (223037, 1), -- Anar of Water: equipment from the four Water minis
    (223032, 7), -- Terlok of Earth: A Mystical Arbitor of Earth loot
    (223018, 3), -- Kazrok of Fire: named fire loot
    (223029, 4), -- Rythor of the Undead: Bert/Saryrn/Terris/Zek/Mith Marr loot
    (223044, 11), -- Neimon of Air: Xegony event mini loot
    (223075, 11), -- Windshapen Warlord: Xegony event mini loot
    (223072, 2), -- Earthen Overseer: Gintolaken/Avatar of Earth loot
    (223074, 10), -- War Shapen Emissary: Saryrn loot
    (223073, 10), -- Gutripping War Beast: Saryrn loot
    (223076, 9), -- Ralthos Enrok: Terris loot
    (223084, 5), (223083, 5), -- P3 wave 1: Tier 3 Zek loot
    (223090, 6), (223091, 6), -- P3 wave 2: Torch of Lxvanvom
    (223096, 5), (223097, 5), -- P3 wave 3: Tier 3 Zek loot
    (223101, 12), (223105, 12), -- P3 wave 4: Elemental armor
    (223109, 5), (223108, 5), -- P3 wave 5: Tier 3 Zek loot
    (223115, 12), (223116, 12), -- P3 wave 6: Elemental armor
    (223124, 12), (223123, 12), -- P3 wave 7: Elemental armor
    (223132, 12), (223131, 12); -- P3 wave 8: Elemental armor

-- These armor rolls are independent of the equipment rolls above.
INSERT INTO jan_time_theme_boss (npc_id, pool_id) VALUES
    (223037, 12), -- Anar of Water
    (223032, 12), -- Terlok of Earth
    (223018, 12), -- Kazrok of Fire
    (223044, 12), -- Neimon of Air
    (223072, 12), -- Earthen Overseer
    (223073, 12), -- Gutripping War Beast
    (223074, 12), -- War Shapen Emissary
    (223075, 12), -- Windshapen Warlord of Air
    (223076, 12); -- Ralthos Enrok

INSERT INTO jan_time_theme_required
SELECT COUNT(*) = 35
FROM jan_time_theme_boss b
JOIN jan_time_boss base ON base.npc_id = b.npc_id;

-- Remove retired rolls if this patch is reapplied over the earlier draft.
DELETE e
FROM loottable_entries e
JOIN jan_time_boss b ON b.bonus_table_id = e.loottable_id
JOIN lootdrop d ON d.id = e.lootdrop_id
WHERE (b.npc_id = 223032 AND d.name = 'PQ Jan Time Theme - Earth')
   OR (b.npc_id IN (223083, 223084, 223090, 223091, 223096, 223097,
                    223101, 223105, 223108, 223109, 223115, 223116,
                    223123, 223124, 223131, 223132)
       AND d.name IN ('PQ Jan Time Theme - Rallos', 'PQ Jan Time Theme - Bertoxxulous',
                      'PQ Jan Time Theme - Cazic', 'PQ Jan Time Theme - Innoruuk',
                      'PQ Jan Time Theme - Terris', 'PQ Jan Time Theme - Saryrn'));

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
    jan_time_theme_item,
    jan_time_theme_pool, jan_time_required, jan_time_boss, jan_time_item, jan_time_pool;
