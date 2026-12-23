-- Temporary test aid: on the first turn of each human player, report the
-- coordinates of every Great River plot and add a clickable notification.
-- Remove this file (and its include in SPInit.lua) once the Great River
-- locations are no longer hard to find.

local SP_GreatRiverLocated = {};

function SP_LocateGreatRiver(playerID)
	local player = Players[playerID];
	if not player or not player:IsHuman() then
		return;
	end
	if SP_GreatRiverLocated[playerID] then
		return;
	end
	SP_GreatRiverLocated[playerID] = true;

	local featureID;
	for f in GameInfo.Features() do
		if f.Type == "FEATURE_SP_GREAT_RIVER" then
			featureID = f.ID;
		end
	end
	if not featureID then
		return;
	end

	local iW, iH = Map.GetGridSize();
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local plot = Map.GetPlot(x, y);
			if plot and plot:GetFeatureType() == featureID then
				local text = "Great River at (" .. x .. ", " .. y .. ")";
				print("SP_GR: locator " .. text);
				player:AddNotification(NotificationTypes.NOTIFICATION_GENERIC, text, "Great River", x, y);
			end
		end
	end
end

GameEvents.PlayerDoTurn.Add(SP_LocateGreatRiver);
