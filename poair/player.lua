local authorizations = {};
local rainbow_authorizations = {};
local AUTHORIZATION_SECONDS = 300;
local RAINBOW_AUTHORIZATION_SECONDS = 3600;
local WIND_ETCHED_KEY = 28638;
local PRISMATIC_RECLUSE = 215001;
local RAINBOW_RECLUSE_TAG = "xegony_mini_rainbow_recluse";
local RAINBOW_RECLUSE_COOLDOWN_SECONDS = 600;
local rainbow_recluse_ready_at = 0;
local RAINBOW_RECLUSE_LOCS = {
	{-22, 0, 2},
	{-12, 0, 2},
	{-17, -5, 2},
	{-17, 5, 2},
};

local function GetAuthorizationKey(client)
	local raid = client:GetRaid();
	if ( raid and raid.valid ) then
		return "raid:" .. raid:GetID();
	end

	local group = client:GetGroup();
	if ( group and group:GroupCount() > 0 ) then
		return "group:" .. group:GetID();
	end

	return nil;
end

local function Authorize(client, grants, duration)
	local key = GetAuthorizationKey(client);
	if key then
		grants[key] = eq.clock() + duration;
	end
end

local function HasAuthorization(client, grants)
	local key = GetAuthorizationKey(client);
	return key and grants[key] and eq.clock() < grants[key];
end

local function SpawnRainbowRecluses()
	local npcs = eq.get_entity_list():GetNPCList();
	for npc in npcs.entries do
		if npc.valid and npc:GetNPCTypeID() == PRISMATIC_RECLUSE and npc:GetHP() > 0
			and npc:GetEntityVariable(RAINBOW_RECLUSE_TAG) == "1" then
			return;
		end
	end

	-- One keyless spawn per instance every 10 minutes.
	-- Use epoch seconds because the quest clock wraps every 2^32 milliseconds.
	local now = os.time();
	if now < rainbow_recluse_ready_at then
		return;
	end
	rainbow_recluse_ready_at = now + RAINBOW_RECLUSE_COOLDOWN_SECONDS;

	for _, loc in ipairs(RAINBOW_RECLUSE_LOCS) do
		local npc = eq.spawn2(PRISMATIC_RECLUSE, 0, 0, loc[1], loc[2], loc[3], 130);
		if npc and npc.valid then
			npc:SetEntityVariable(RAINBOW_RECLUSE_TAG, "1");
		end
	end
end

function MoveGroup(zone, client, dist, x, y, z, h)
	local group = client:GetGroup();
	local raid = client:GetRaid();

	if ( group and group:GroupCount() > 0 ) then
		for i = 0, 5 do
			local member = group:GetMember(i):CastToClient();

			if ( member.valid ) then
				if ( member:CalculateDistance(client:GetX(), client:GetY(), client:GetZ()) < dist ) then
					member:MovePC(zone, x, y, z, h*2);
					if ( member:GetPet().valid ) then
						if ( member:GetPet():Charmed() ) then
							member:GetPet():BuffFadeByEffect(22); -- charm
						else
							member:GetPet():GMMove(x, y, z, 0);
						end
					end
					eq.get_entity_list():RemoveFromHateLists(member);
				end
			end
		end
		
	elseif ( raid and raid.valid ) then
		local raidGroupID = raid:GetGroup(client:GetName());
		local member;
		for i = 0, 71 do
			member = raid:GetMember(i);
			
			if ( member and member.valid and raid:GetGroup(member:GetName()) == raidGroupID ) then
			
				if ( member:CalculateDistance(client:GetX(), client:GetY(), client:GetZ()) < dist ) then
					member:MovePC(zone, x, y, z, h*2);
					if ( member:GetPet().valid ) then
						if ( member:GetPet():Charmed() ) then
							member:GetPet():BuffFadeByEffect(22); -- charm
						else
							member:GetPet():GMMove(x, y, z, 0);
						end
					end
					eq.get_entity_list():RemoveFromHateLists(member);
				end
			end
		end		
	else
		client:MovePC(zone, x, y, z, h*2);
		
		if ( client:GetPet().valid ) then
			if ( client:GetPet():Charmed() ) then
				client:GetPet():BuffFadeByEffect(22); -- charm
			else
				client:GetPet():GMMove(x, y, z, 0);
			end
		end
		eq.get_entity_list():RemoveFromHateLists(client);
	end
end

function event_click_door(e)
	local door_id = e.door:GetDoorID();
	if door_id ~= 1 and door_id ~= 3 then
		return;
	end

	local client = e.self;
	local is_mini_rainbow = door_id == 3;
	local grants = is_mini_rainbow and rainbow_authorizations or authorizations;
	local duration = is_mini_rainbow and RAINBOW_AUTHORIZATION_SECONDS or AUTHORIZATION_SECONDS;
	local has_key = client:GetItemIDAt(0) == WIND_ETCHED_KEY;
	if has_key and not client:GetGM() and not client:KeyRingCheck(WIND_ETCHED_KEY) then
		client:KeyRingAdd(WIND_ETCHED_KEY);
	end
	local has_keyring_key = not client:GetGM() and client:KeyRingCheck(WIND_ETCHED_KEY);

	if has_key or has_keyring_key then
		Authorize(client, grants, duration);
	end

	if has_key or has_keyring_key or HasAuthorization(client, grants) or client:GetGM() then
		client:MovePC(215, -617, 5, 1450, 64 * 2);

		local pet = client:GetPet();
		if pet.valid then
			if pet:Charmed() then
				pet:BuffFadeByEffect(22); -- charm
			else
				pet:GMMove(-617, 5, 1450, 0);
			end
		end

		eq.get_entity_list():RemoveFromHateLists(client);
	elseif is_mini_rainbow then
		SpawnRainbowRecluses();
	end
end
