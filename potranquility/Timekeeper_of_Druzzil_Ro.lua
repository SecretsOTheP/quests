local function can_control(e)
	if (eq.get_rule("Quarm:EnableGuildInstanceRespawnControl") ~= "true") then
		e.other:Message(0,"The Timekeeper of Druzzil Ro tells you, 'Hmm. No, no... the temporal weave is quite stubborn at the moment. Best not tug at it.");
		return false;
	end

	if (e.other:GuildID() < 2) then
		e.other:Message(0,"The Timekeeper of Druzzil Ro tells you, 'Ah, but you have no guild-bound realities for me to meddle with! What exactly would you have me alter?");
		return false;
	end

	if (e.other:GuildRank() < 1) then
		e.other:Message(0,"The Timekeeper of Druzzil Ro tells you, 'Temporal meddling on this scale requires a bit of authority. Bring me one of your guild's leaders or officers.");
		return false;
	end

	return true;
end

function event_say(e)
	if (e.message:findi("hail")) then
		if (not can_control(e)) then
			return;
		end

		if (e.other:GetGuildInstanceRespawnsEnabled()) then
			e.other:Message(0,
				"The Timekeeper of Druzzil Ro tells you, 'Your guild's thread moves at its natural pace. If I [slow down] its weave, creatures slain afterward will take longer to return. I will draw everyone in the affected Planes back to Tranquility while the thread settles. You may return with the same raid and guests. The Plane of Time follows laws even I dare not disturb.'"
			);
		else
			e.other:Message(0,
				"The Timekeeper of Druzzil Ro tells you, 'Time moves slowly within your guild's Planar Thread. If I [restore] its natural rhythm, creatures slain afterward will return at their usual pace. I will draw everyone in the affected Planes back to Tranquility while the thread settles. You may return with the same raid and guests. The Plane of Time follows laws even I dare not disturb.'"
			);

		end

	elseif (e.message:findi("slow down")) then
		if (not can_control(e)) then
			return;
		end
		if (not e.other:GetGuildInstanceRespawnsEnabled()) then
			e.other:Message(0,"The Timekeeper of Druzzil Ro tells you, 'Your guild's thread is already moving slowly. There is nothing to change.'");
			return;
		end

		if (e.other:SetGuildInstanceRespawnsEnabled(false)) then
			e.other:Message(0,
				"The Timekeeper of Druzzil Ro tells you, 'There we are. Time moves more slowly within your guild's Planar Thread, and creatures slain from this point forward will take longer to return. I have drawn everyone in the affected Planes back to Tranquility. You may venture forth again with your raid.'"
			);
		else
			e.other:Message(0,
				"The Timekeeper of Druzzil Ro tells you, 'Easy now! The thread is still settling from the last adjustment. Return when the temporal weave has had time to rest."
			);
		end

	elseif (e.message:findi("restore")) then
		if (not can_control(e)) then
			return;
		end
		if (e.other:GetGuildInstanceRespawnsEnabled()) then
			e.other:Message(0,"The Timekeeper of Druzzil Ro tells you, 'Your guild's thread already moves at its natural pace. There is nothing to restore.'");
			return;
		end

		if (e.other:SetGuildInstanceRespawnsEnabled(true)) then
			require("air_trash_retention").restore_guild(e.other:GuildID());
			e.other:Message(0,
				"The Timekeeper of Druzzil Ro tells you, 'The temporal thread settles into its natural rhythm. Creatures slain from this point forward will return at their usual pace. I have drawn everyone in the affected Planes back to Tranquility. You may venture forth again with your raid.'"
			);
		else
			e.other:Message(0,
				"The Timekeeper of Druzzil Ro tells you, 'Easy now! The thread is still settling from the last adjustment. Return when the temporal weave has had time to rest."
			);
		end
	end
end
