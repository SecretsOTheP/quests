function event_say(e)
	if(e.message:findi("hail")) then
		e.self:Say("Hey there! Wanna test your luck? I have here my mystery satchel filled with gifts. Sometimes you get something nice, and sometimes ya get nothing at all. Wanna give it a shot? It only costs four funnies.");
	end
end

function event_trade(e)
	local item_lib = require("items");
	
	if(item_lib.check_turn_in(e.self, e.trade, {item1 = 9504,item2 = 9504,item3 = 9504,item4 = 9504}, 0)) then
		e.self:Emote("reaches into her satchel and pulls out a small box. 'Here ya go! Enjoy it. Come back soon. Just a warning though, I cant give you a box that you already have. There isn't enough for everyone you know!'");
		if (e.other:IsSelfFound() >= 1 or e.other:IsSoloOnly() >= 1) then -- Self found players will always receive an item relevant to their class, if available
			if (e.other:GetClass() == 2) then -- Cleric
				e.other:QuestReward(e.self,0,0,0,0,9511); -- White Box
			elseif (e.other:GetClass() == 6) then -- Druid
				e.other:QuestReward(e.self,0,0,0,0,9508); -- Black Box
			elseif (e.other:GetClass() == 7) then -- Monk
				e.other:QuestReward(e.self,0,0,0,0,9513); -- Grey Box
			elseif (e.other:GetClass() == 10) then -- Shaman
				e.other:QuestReward(e.self,0,0,0,0,9512); -- Silver Box
			elseif (e.other:GetClass() == 11) then -- Necromancer
				e.other:QuestReward(e.self,0,0,0,0,9507); -- Green Box
			elseif (e.other:GetClass() == 12) then -- Wizard
				e.other:QuestReward(e.self,0,0,0,0,eq.ChooseRandom(9505,6877)); -- Red Box or Lure of Frost Idol
			elseif (e.other:GetClass() == 13) then -- Magician
				e.other:QuestReward(e.self,0,0,0,0,9506); -- Blue Box
			elseif (e.other:GetClass() == 14) then -- Enchanter
				e.other:QuestReward(e.self,0,0,0,0,9509); -- Purple Box
			else
				e.other:QuestReward(e.self,0,0,0,0,eq.ChooseRandom(9505,9506,9507,9508,9509,9511,9512,9513,6877)); -- Other classes still get a random item
			end
		else -- Not Self found, normal random quest reward
			e.other:QuestReward(e.self,0,0,0,0,eq.ChooseRandom(9505,9506,9507,9508,9509,9511,9512,9513,6877));
		end
	end
	item_lib.return_items(e.self, e.other, e.trade)
end
