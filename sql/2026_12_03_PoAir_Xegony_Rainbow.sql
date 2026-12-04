-- Apply manually with the matching poair/player.lua.
-- Door 3 has no native destination. Lua handles access and transport.
-- If door 3 already exists, inspect it before applying to that database.
INSERT INTO doors
    (doorid, zone, name, pos_x, pos_y, pos_z, heading, opentype, lockpick, dest_zone)
SELECT 3, 'poair', 'POARNBOW502', -17, 0, 2, 130, 58, -1, 'NONE'
WHERE NOT EXISTS (SELECT 1 FROM doors WHERE zone = 'poair' AND doorid = 3);

SELECT doorid, zone, name, pos_x, pos_y, pos_z, heading, dest_zone
FROM doors
WHERE zone = 'poair' AND doorid = 3;
