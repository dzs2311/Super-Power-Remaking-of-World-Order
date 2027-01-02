------------------------------------------------
-- Modified Unit Panel, by whoward69, updated for BNW by Vicevirtuoso
-------------------------------------------------
include("IconSupport");
include("InstanceManager");

local bIsBNW = ContentManager.IsActive("6DA07636-4123-4018-B643-6575B4EC336B", ContentType.GAMEPLAY)
if bIsBNW == true then
	print("BNW Unitpanel loaded")
else
	print("G&K Unitpanel loaded")
end

local g_PrimaryIM    = InstanceManager:new("UnitAction", "UnitActionButton", Controls.PrimaryStack);
local g_SecondaryIM  = InstanceManager:new("UnitAction", "UnitActionButton", Controls.SecondaryStack);
local g_SecondaryAIM = InstanceManager:new("UnitAction", "UnitActionButton", Controls.SecondaryAStack or Controls.SecondaryStack);
local g_BuildIM      = InstanceManager:new("UnitAction", "UnitActionButton", Controls.WorkerActionPanel);
local g_PromotionIM  = InstanceManager:new("UnitAction", "UnitActionButton", Controls.WorkerActionPanel);

local g_EarnedPromotionIM = InstanceManager:new("EarnedPromotionInstance", "UnitPromotionImage",
	Controls.EarnedPromotionStack);

----------------------SP two Rows of Promotions-------------------
local g_EarnedPromotionIM2 = InstanceManager:new("EarnedPromotionInstance", "UnitPromotionImage",
	Controls.EarnedPromotionStack2 or Controls.EarnedPromotionStack);
----------------------SP two Rows of Promotions END-------------------


local tipControlTable = {};
TTManager:GetTypeControlTable("TypeUnitAction", tipControlTable);

local g_CurrentActions = {}; --CurrentActions associated with each button
local g_lastUnitID = -1; -- Used to determine if a different unit has been selected.
local g_ActionButtons = {};
local g_PromotionsOpen = false;
local g_SecondaryOpen = false;
local g_WorkerActionPanelOpen = false;

-- local MaxDamage = GameDefines.MAX_HIT_POINTS;

local promotionsTexture = "Promotions512.dds";

local unitPortraitSize = Controls.UnitPortrait:GetSize().x;
local actionIconSize = 64;
if OptionsManager.GetSmallUIAssets() and not UI.IsTouchScreenEnabled() then
	actionIconSize = 45;
end

--
-- MODS START
--
bOkayToProcess = true;
local addinActions = {}
local addinBuilds = {}

function OnUnitPanelActionAddin(action)
	--print(string.format("Adding UnitPanel action %s (%s)", Locale.ConvertTextKey(action.Title), action.Name))
	table.insert(addinActions, action)
end
LuaEvents.UnitPanelActionAddin.Add(OnUnitPanelActionAddin)

function OnUnitPanelActionRemove(action)
	for key, value in pairs(addinActions) do
		if value.Name == action.Name then
			table.remove(addinActions, key)
		end
	end
end
LuaEvents.UnitPanelActionRemove.Add(OnUnitPanelActionRemove)

function OnUnitPanelBuildAddin(build)
	--print(string.format("Adding UnitPanel build %s (%s)", Locale.ConvertTextKey(build.Title), build.Name))
	table.insert(addinBuilds, build)
end
LuaEvents.UnitPanelBuildAddin.Add(OnUnitPanelBuildAddin)

function OnUnitPanelBuildRemove(build)
	for key, value in pairs(addinBuilds) do
		if value.Name == build.Name then
			table.remove(addinBuilds, key)
		end
	end
end
LuaEvents.UnitPanelBuildRemove.Add(OnUnitPanelBuildRemove)

addins = {}
-- handle UnitPanelAddins
for addin in Modding.GetActivatedModEntryPoints("UnitPanelAddin") do
	local addinFile = addin.File;
	local extension = Path.GetExtension(addinFile);
	local path = string.sub(addinFile, 1, #addinFile - #extension);
	ptr = ContextPtr:LoadNewContext(path)
	table.insert(addins, ptr)
end
--
-- MODS END
--

--------------------------------------------------------------------------------
-- this maps from the normal instance names to the build city control names
-- so we can use the same code to set it up
--------------------------------------------------------------------------------
local g_BuildCityControlMap = {
	UnitActionButton = Controls.BuildCityButton,
	--UnitActionMouseover = Controls.BuildCityMouseover,
	--UnitActionText      = Controls.BuildCityText,
	--UnitActionHotKey    = Controls.BuildCityHotKey,
	--UnitActionHelp      = Controls.BuildCityHelp,
};

local direction_types = {
	DirectionTypes.DIRECTION_NORTHEAST,
	DirectionTypes.DIRECTION_EAST,
	DirectionTypes.DIRECTION_SOUTHEAST,
	DirectionTypes.DIRECTION_SOUTHWEST,
	DirectionTypes.DIRECTION_WEST,
	DirectionTypes.DIRECTION_NORTHWEST
};

--------------------------------------------------------------------------------
--------------------------------------------------------------------------------
function OnPromotionButton()
	g_PromotionsOpen = not g_PromotionsOpen;

	if g_PromotionsOpen then
		Controls.PromotionStack:SetHide(false);
	else
		Controls.PromotionStack:SetHide(true);
	end
end

Controls.PromotionButton:RegisterCallback(Mouse.eLClick, OnPromotionButton);


--------------------------------------------------------------------------------
--------------------------------------------------------------------------------
function OnSecondaryButton()
	g_SecondaryOpen = not g_SecondaryOpen;

	if g_SecondaryOpen then
		Controls.SecondaryStack:SetHide(false);
		if Controls.SecondaryAStack then Controls.SecondaryAStack:SetHide(false) end
		Controls.SecondaryStretchy:SetHide(false);
		Controls.SecondaryImageOpen:SetHide(true);
		Controls.SecondaryImageClosed:SetHide(false);
		Controls.SecondaryButton:SetToolTipString(Locale.ConvertTextKey("TXT_KEY_SECONDARY_O_TEXT"));

	else
		Controls.SecondaryStack:SetHide(true);
		if Controls.SecondaryAStack then Controls.SecondaryAStack:SetHide(true) end
		Controls.SecondaryStretchy:SetHide(true);
		Controls.SecondaryImageOpen:SetHide(false);
		Controls.SecondaryImageClosed:SetHide(true);
		Controls.SecondaryButton:SetToolTipString(Locale.ConvertTextKey("TXT_KEY_SECONDARY_C_TEXT"));
	end
end

Controls.SecondaryButton:RegisterCallback(Mouse.eLClick, OnSecondaryButton);


local GetActionIconIndexAndAtlas = {
	[ActionSubTypes.ACTIONSUBTYPE_PROMOTION] = function(action)
		local thisPromotion = GameInfo.UnitPromotions[action.CommandData];
		return thisPromotion.PortraitIndex, thisPromotion.IconAtlas;
	end,

	[ActionSubTypes.ACTIONSUBTYPE_INTERFACEMODE] = function(action)
		local info = GameInfo.InterfaceModes[action.Type];
		return info.IconIndex, info.IconAtlas;
	end,

	[ActionSubTypes.ACTIONSUBTYPE_MISSION] = function(action)
		local info = GameInfo.Missions[action.Type];
		return info.IconIndex, info.IconAtlas;
	end,

	[ActionSubTypes.ACTIONSUBTYPE_COMMAND] = function(action)
		local info = GameInfo.Commands[action.Type];
		return info.IconIndex, info.IconAtlas;
	end,

	[ActionSubTypes.ACTIONSUBTYPE_AUTOMATE] = function(action)
		local info = GameInfo.Automates[action.Type];
		return info.IconIndex, info.IconAtlas;
	end,

	[ActionSubTypes.ACTIONSUBTYPE_BUILD] = function(action)
		local info = GameInfo.Builds[action.Type];
		return info.IconIndex, info.IconAtlas;
	end,

	[ActionSubTypes.ACTIONSUBTYPE_CONTROL] = function(action)
		local info = GameInfo.Controls[action.Type];
		return info.IconIndex, info.IconAtlas;
	end,
};

function HookupActionIcon(action, actionIconSize, icon)

	local f = GetActionIconIndexAndAtlas[action.SubType];
	if (f ~= nil) then
		local iconIndex, iconAtlas = f(action);
		IconHookup(iconIndex, actionIconSize, iconAtlas, icon);
	else
		print(action.Type);
		print(action.SubType);
		error("Could not find method to obtain action icon.");
	end
end

--------------------------------------------------------------------------------
-- Refresh unit actions
--------------------------------------------------------------------------------
-- Use the normal build buttons. The DLL owns legality and rechecks the target on execution.
local function RiverBuildTargets(unit, action, cache)
	if not unit or not action or action.SubType ~= ActionSubTypes.ACTIONSUBTYPE_BUILD then return end
	local build = GameInfo.Builds[action.MissionData]
	if not build then return end
	local imp = build.ImprovementType and GameInfo.Improvements[build.ImprovementType]
	if not (build.Repair == true or build.Repair == 1 or (imp and
		(imp.RiverBankBuild == 1 or imp.RiverBankBuild == true))) then return end
	cache = cache or {}
	if not cache.plots then
		cache.plots = {}
		local river = GameInfoTypes.FEATURE_SP_GREAT_RIVER
		local bank = unit:GetPlot()
		if not river or not bank or bank:GetFeatureType() == river or bank:IsWater() then return end
		cache.bank = bank
		for d = 0, 5 do
			local p = Map.PlotDirection(bank:GetX(), bank:GetY(), d)
			if p and p:GetFeatureType() == river then cache.plots[#cache.plots + 1] = p end
		end
	end
	local bank = cache.bank
	local sites, blocked = {}, {}
	for _, p in ipairs(cache.plots) do
		if unit:CanBuild(p, build.ID, 0, 1, 1) then
			sites[#sites + 1] = p:GetPlotIndex()
		elseif imp and p:GetOwner() == unit:GetOwner() and p:IsVisible(Game.GetActiveTeam(), false) then
			blocked[#blocked + 1] = p:GetPlotIndex()
		end
	end
	if #sites == 0 then
		if #blocked > 0 then
			if not cache.builds then
				cache.builds = {}
				for row in GameInfo.Unit_Builds{UnitType=GameInfo.Units[unit:GetUnitType()].Type} do cache.builds[row.BuildType] = true end
			end
			if cache.builds[build.Type] then return nil, blocked end
		end
		return
	end
	if unit:CanBuild(bank, build.ID, 0, 1) then sites[#sites + 1] = bank:GetPlotIndex() end
	return sites, blocked
end

-- Resolve grouped actions once per panel refresh. Recompute on click/hover:
-- a different adjacent crossing can have a different legal upgrade.
local function BuildChoices(unit, could, now, cache)
	local choices, groups = {}, {}
	for id = 0, #GameInfoActions do
		local action = GameInfoActions[id]
		local build = action.Visible and action.SubType == ActionSubTypes.ACTIONSUBTYPE_BUILD and GameInfo.Builds[action.MissionData]
		if build and build.BuildGroup and build.BuildGroup ~= "" then
			choices[id] = false
			local tech = build.PrereqTech and GameInfo.Technologies[build.PrereqTech]
			if not tech or Teams[Game.GetActiveTeam()]:GetTeamTechs():HasTech(tech.ID) then
				local sites, blocked = RiverBuildTargets(unit, action, cache)
				if sites or blocked or could(id) then
					local key = build.BuildGroup
					groups[key] = groups[key] or {}
					table.insert(groups[key], {id=id, build=build, sites=sites, blocked=blocked,
						enabled=sites ~= nil or (not blocked and now(id))})
				end
			end
		end
	end
	for _, group in pairs(groups) do
		table.sort(group, function(a,b)
			if a.enabled ~= b.enabled then return a.enabled end
			local x,y = a.build.BuildGroupPriority, b.build.BuildGroupPriority
			if x ~= y then return x > y end
			return a.id < b.id
		end)
		local best = group[1]
		choices[best.id] = best
		if best.sites then
			local sites, byPlot, blocked = {}, {}, {}
			for _, entry in ipairs(group) do
				for _, index in ipairs(entry.sites or {}) do
					if not byPlot[index] then
						byPlot[index] = entry.build.ID
						sites[#sites+1] = index
					end
				end
			end
			for _, index in ipairs(best.blocked or {}) do
				if not byPlot[index] then blocked[#blocked+1] = index end
			end
			best.sites, best.blocked, best.byPlot = sites, blocked, byPlot
		end
	end
	return choices
end

local function ActionSites(unit, id)
	local action = GameInfoActions[id]
	local build = action.SubType == ActionSubTypes.ACTIONSUBTYPE_BUILD and GameInfo.Builds[action.MissionData]
	if unit and build and build.BuildGroup and build.BuildGroup ~= "" then
		local choice = BuildChoices(unit, function(i) return Game.CanHandleAction(i,0,1) end,
			function(i) return Game.CanHandleAction(i) end, {})[id]
		if not choice then return nil, nil, nil, true end
		return choice.sites, choice.blocked, choice.byPlot
	end
	return RiverBuildTargets(unit, action)
end

function UpdateUnitActions(unit)

	g_PrimaryIM:ResetInstances();
	g_SecondaryIM:ResetInstances();
	g_SecondaryAIM:ResetInstances();
	g_BuildIM:ResetInstances();
	g_PromotionIM:ResetInstances();
	Controls.BuildCityButton:SetHide(true);
	Controls.WorkerActionPanel:SetHide(true);
	local pActivePlayer = Players[Game.GetActivePlayer()];

	local bShowActionButton;
	local bUnitHasMovesLeft = unit:MovesLeft() > 0;

	-- Text that tells the player this Unit's out of moves this turn
	if bIsBNW == true then
		if (unit:IsTrade()) then
			Controls.UnitStatusInfo:SetHide(true);
			Controls.SecondaryButton:SetHide(true);
			Controls.UnitStatMovement:SetHide(true);
			Controls.UnitStatNameMovement:SetHide(true);
		end
	end
	if (not bUnitHasMovesLeft) then
		Controls.UnitStatusInfo:SetHide(false);
		Controls.SecondaryButton:SetHide(true);
		if bIsBNW == true then
			Controls.UnitStatMovement:SetHide(false);
			Controls.UnitStatNameMovement:SetHide(false);
		end
	else
		Controls.UnitStatusInfo:SetHide(true);
		Controls.SecondaryButton:SetHide(false);
		if bIsBNW == true then
			Controls.UnitStatMovement:SetHide(false);
			Controls.UnitStatNameMovement:SetHide(false);
		end
	end

	local hasPromotion = false;
	local bBuild = false;
	local bPromotion = false;
	local iBuildID;

	Controls.BackgroundCivFrame:SetHide(false);

	local numBuildActions = 0;
	local numPromotions = 0;
	local numPrimaryActions = 0;
	local numSecondaryActions = 0;
	local numSecondaryAActions = 0;

	local numberOfButtonsPerRow = 4;
	local buttonSize = 60;
	local buttonPadding = 8;
	local buttonOffsetX = 16;
	local buttonOffsetY = 40;
	local workerPanelSizeOffsetY = 104;
	if OptionsManager.GetSmallUIAssets() and not UI.IsTouchScreenEnabled() then
		numberOfButtonsPerRow = 6;
		buttonSize = 40;
		buttonPadding = 6;
		workerPanelSizeOffsetY = 86;
	end

	local recommendedBuild = nil;

	local buildCityButtonActive = false;

	-- SP64: one batch test instead of a Game.CanHandleAction call per action for every selection change
	-- (the engine's interface state is read once per batch). Falls back to the per-action call on a DLL
	-- without Game.CanHandleActions.
	local riverCache = {}
	local actionsCould, actionsNow;
	if (Game.CanHandleActions ~= nil) then
		actionsCould = Game.CanHandleActions(nil, true);
		actionsNow = Game.CanHandleActions(nil, false);
	end
	local function CanHandleActionCould(iAction)
		if (actionsCould ~= nil) then
			return actionsCould[iAction] == true;
		end
		return Game.CanHandleAction(iAction, 0, 1);
	end
	local function CanHandleActionNow(iAction)
		if (actionsNow ~= nil) then
			return actionsNow[iAction] == true;
		end
		return Game.CanHandleAction(iAction);
	end
	local choices = bUnitHasMovesLeft and BuildChoices(unit, CanHandleActionCould, CanHandleActionNow, riverCache) or {}
	-- loop over all the game actions
	for iAction = 0, #GameInfoActions, 1 do
		local action = GameInfoActions[iAction];

		-- test CanHandleAction w/ visible flag (ie COULD train if ... )
		if (action.Visible and CanHandleActionCould(iAction)) then
			if (action.SubType == ActionSubTypes.ACTIONSUBTYPE_PROMOTION) then
				hasPromotion = true;
			end
		end
	end


	-- loop over all the game actions
	for iAction = 0, #GameInfoActions, 1 do
		local action = GameInfoActions[iAction];

		local bBuild = false;
		local bPromotion = false;
		local bDisabled = false;

		-- We hide the Action buttons when Units are out of moves so new players aren't confused
		if (
			bUnitHasMovesLeft or action.Type == "COMMAND_CANCEL" or action.Type == "COMMAND_STOP_AUTOMATION" or
				action.SubType == ActionSubTypes.ACTIONSUBTYPE_PROMOTION) then
			bShowActionButton = true;
		else
			bShowActionButton = false;
		end

		-- test CanHandleAction w/ visible flag (ie COULD train if ... )
		local riverSites, blockedSites
		local choice = choices[iAction]
		if choice == false then
			bShowActionButton = false
		elseif choice then
			riverSites, blockedSites = choice.sites, choice.blocked
		elseif bShowActionButton and action.Visible then
			riverSites, blockedSites = RiverBuildTargets(unit, action, riverCache)
		end
		if (bShowActionButton and action.Visible and (riverSites or blockedSites or CanHandleActionCould(iAction)))
		then
			local instance;
			local extraXOffset = 0;
			if (UI.IsTouchScreenEnabled()) then
				extraXOffset = 44;
			end
			if (action.Type == "MISSION_FOUND") then
				instance = g_BuildCityControlMap;
				Controls.BuildCityButton:SetHide(false);
				buildCityButtonActive = true;

			elseif (action.SubType == ActionSubTypes.ACTIONSUBTYPE_PROMOTION) then
				bPromotion = true;
				instance = g_PromotionIM:GetInstance();
				instance.UnitActionButton:SetAnchor("L,B");
				instance.UnitActionButton:SetOffsetVal((numBuildActions % numberOfButtonsPerRow) * buttonSize + buttonPadding +
					buttonOffsetX + extraXOffset,
					math.floor(numBuildActions / numberOfButtonsPerRow) * buttonSize + buttonPadding + buttonOffsetY);
				numBuildActions = numBuildActions + 1;

			elseif (
				(action.SubType == ActionSubTypes.ACTIONSUBTYPE_BUILD or action.Type == "INTERFACEMODE_ROUTE_TO") and
					hasPromotion == false) then

				bBuild = true;
				iBuildID = action.MissionData;
				instance = g_BuildIM:GetInstance();
				instance.UnitActionButton:SetAnchor("L,B");
				instance.UnitActionButton:SetOffsetVal((numBuildActions % numberOfButtonsPerRow) * buttonSize + buttonPadding +
					buttonOffsetX + extraXOffset,
					math.floor(numBuildActions / numberOfButtonsPerRow) * buttonSize + buttonPadding + buttonOffsetY);
				numBuildActions = numBuildActions + 1;
				if (riverSites or not blockedSites) and recommendedBuild == nil and unit:IsActionRecommended(iAction) then

					recommendedBuild = iAction;

					local buildInfo = GameInfo.Builds[action.Type];
					IconHookup(buildInfo.IconIndex, actionIconSize, buildInfo.IconAtlas, Controls.RecommendedActionImage);
					Controls.RecommendedActionButton:RegisterCallback(Mouse.eLClick, OnUnitActionClicked);
					Controls.RecommendedActionButton:SetVoid1(iAction);
					Controls.RecommendedActionButton:SetToolTipCallback(TipHandler);
					local text = action.TextKey or action.Type or "Action" .. (buttonIndex - 1);
					local convertedKey = Locale.ConvertTextKey(choice and choice.build.BuildGroup or text);
					if bIsBNW == true then
						local foo = Locale.Lookup("TXT_KEY_UPANEL_RECOMMENDED");
						Controls.RecommendedActionLabel:SetText(foo .. "[NEWLINE]" .. convertedKey);
					else
						Controls.RecommendedActionLabel:SetText(convertedKey);
					end
				end

			elseif (action.OrderPriority > 100) then
				instance = g_PrimaryIM:GetInstance();
				numPrimaryActions = numPrimaryActions + 1;

			else
				instance = g_SecondaryIM:GetInstance();
				numSecondaryActions = numSecondaryActions + 1;
			end

			-- test w/o visible flag (ie can train right now)
			if not riverSites and (blockedSites or not CanHandleActionNow(iAction)) then
				bDisabled = true;
				instance.UnitActionButton:SetAlpha(0.4);
				instance.UnitActionButton:SetDisabled(true);
			else
				instance.UnitActionButton:SetAlpha(1.0);
				instance.UnitActionButton:SetDisabled(false);
			end

			if (instance.UnitActionIcon ~= nil) then
				HookupActionIcon(action, actionIconSize, instance.UnitActionIcon);
			end
			instance.UnitActionButton:RegisterCallback(Mouse.eLClick, OnUnitActionClicked);
			instance.UnitActionButton:SetVoid1(iAction);
			instance.UnitActionButton:SetToolTipCallback(TipHandler)

		end
	end

	--
	-- MODS START
	--
	local function SetToolTip(sTitle, sToolTip)
		local ttTable = {}
		TTManager:GetTypeControlTable("TypeUnitAction", ttTable)

		ttTable.UnitActionHelp:SetText(string.format("[NEWLINE]%s", Locale.ConvertTextKey(sToolTip)))
		ttTable.UnitActionText:SetText(string.format("[COLOR_POSITIVE_TEXT]%s[ENDCOLOR]", Locale.ConvertTextKey(sTitle)))
		ttTable.UnitActionHotKey:SetText("")

		ttTable.UnitActionMouseover:DoAutoSize()
		local mouseoverSize = ttTable.UnitActionMouseover:GetSize();
		if (mouseoverSize.x < 350) then
			ttTable.UnitActionMouseover:SetSizeVal(350, mouseoverSize.y)
		end
	end

	for _, action in pairs(addinActions) do
		if bOkayToProcess and (action.Condition == nil or
			(type(action.Condition) == "function" and action.Condition(action, unit)) or
			(type(action.Condition) ~= "function" and action.Condition))
		then
			local instance;
			if ((tonumber(action.OrderPriority) or 200) > 100) then
				instance = g_PrimaryIM:GetInstance()
				numPrimaryActions = numPrimaryActions + 1
			else
				instance = g_SecondaryAIM:GetInstance()
				numSecondaryAActions = numSecondaryAActions + 1
			end

			if ((type(action.Disabled) == "function" and action.Disabled(action, unit)) or
				(type(action.Disabled) ~= "function" and action.Disabled))
			then
				instance.UnitActionButton:SetAlpha(0.4)
				instance.UnitActionButton:SetDisabled(true)
			else
				instance.UnitActionButton:SetAlpha(1.0)
				instance.UnitActionButton:SetDisabled(false)
			end

			IconHookup(action.PortraitIndex, actionIconSize, action.IconAtlas, instance.UnitActionIcon)
			local sTitle
			if (type(action.Title) == "function") then
				sTitle = action.Title(action, unit)
			else
				sTitle = action.Title
			end

			local sToolTip
			if (type(action.ToolTip) == "function") then
				sToolTip = action.ToolTip(action, unit)
			else
				sToolTip = action.ToolTip
			end
			instance.UnitActionButton:SetToolTipCallback(function() SetToolTip(sTitle, sToolTip) end)

			if (type(action.Action) == "function") then
				instance.UnitActionButton:RegisterCallback(Mouse.eLClick, function() action.Action(action, unit, Mouse.eLClick) end)
				instance.UnitActionButton:RegisterCallback(Mouse.eRClick, function() action.Action(action, unit, Mouse.eRClick) end)
			else
				instance.UnitActionButton:RegisterCallback(Mouse.eLClick, function() end)
				instance.UnitActionButton:RegisterCallback(Mouse.eRClick, function() end)
			end
		end
	end

	for _, build in pairs(addinBuilds) do
		if (build.Condition == nil or
			(type(build.Condition) == "function" and build.Condition(build, unit)) or
			(type(build.Condition) ~= "function" and build.Condition))
		then
			local instance = g_BuildIM:GetInstance()
			instance.UnitActionButton:SetAnchor("L,B")
			instance.UnitActionButton:SetOffsetVal((numBuildActions % numberOfButtonsPerRow) * buttonSize + buttonPadding +
				buttonOffsetX, math.floor(numBuildActions / numberOfButtonsPerRow) * buttonSize + buttonPadding + buttonOffsetY)
			numBuildActions = numBuildActions + 1

			if ((type(build.Disabled) == "function" and build.Disabled(build, unit)) or
				(type(build.Disabled) ~= "function" and build.Disabled))
			then
				instance.UnitActionButton:SetAlpha(0.4)
				instance.UnitActionButton:SetDisabled(true)
			else
				instance.UnitActionButton:SetAlpha(1.0)
				instance.UnitActionButton:SetDisabled(false)
			end

			IconHookup(build.PortraitIndex, actionIconSize, build.IconAtlas, instance.UnitActionIcon)
			local sToolTip
			if (type(build.ToolTip) == "function") then
				sToolTip = build.ToolTip(build, unit)
			else
				sToolTip = build.ToolTip
			end
			instance.UnitActionButton:SetToolTipCallback(function() SetToolTip(build.Title, sToolTip) end)

			if (type(build.Build) == "function") then
				instance.UnitActionButton:RegisterCallback(Mouse.eLClick, function() build.Build(build, unit, Mouse.eLClick) end)
				instance.UnitActionButton:RegisterCallback(Mouse.eRClick, function() build.Build(build, unit, Mouse.eRClick) end)
			else
				instance.UnitActionButton:RegisterCallback(Mouse.eLClick, function() end)
				instance.UnitActionButton:RegisterCallback(Mouse.eRClick, function() end)
			end

			if (recommendedBuild == nil and
				((type(build.Recommended) == "function" and build.Recommended(build, unit)) or
					(type(build.Recommended) ~= "function" and build.Recommended)))
			then
				recommendedBuild = build;
				IconHookup(build.PortraitIndex, actionIconSize, build.IconAtlas, Controls.RecommendedActionImage)

				if (type(build.Build) == "function") then
					Controls.RecommendedActionButton:RegisterCallback(Mouse.eLClick,
						function() build.Build(build, unit, Mouse.eLClick) end)
					Controls.RecommendedActionButton:RegisterCallback(Mouse.eRClick,
						function() build.Build(build, unit, Mouse.eRClick) end)
				else
					Controls.RecommendedActionButton:RegisterCallback(Mouse.eLClick, function() end)
					Controls.RecommendedActionButton:RegisterCallback(Mouse.eRClick, function() end)
				end

				Controls.RecommendedActionButton:SetToolTipCallback(function() SetToolTip(build.Title, sToolTip) end)
				Controls.RecommendedActionLabel:SetText(Locale.ConvertTextKey(build.Title))
			end
		end
	end
	--
	-- MODS END
	--

	--if hasPromotion == true then
	--Controls.PromotionButton:SetHide( false );
	--else
	--Controls.PromotionButton:SetHide( true );
	--end
	Controls.PromotionStack:SetHide(true);

	g_PromotionsOpen = false;

	Controls.PrimaryStack:CalculateSize();
	Controls.PrimaryStack:ReprocessAnchoring();

	local stackSize = Controls.PrimaryStack:GetSize();
	local stretchySize = Controls.PrimaryStretchy:GetSize();
	local buildCityButtonSize = 0;
	if buildCityButtonActive then
		if OptionsManager.GetSmallUIAssets() and not UI.IsTouchScreenEnabled() then
			buildCityButtonSize = 36;
		else
			buildCityButtonSize = 60;
		end
	end
	Controls.PrimaryStretchy:SetSizeVal(stretchySize.x, stackSize.y + buildCityButtonSize + 348);

	if (numPrimaryActions > 0) then
		Controls.PrimaryStack:SetHide(false);
		Controls.PrimaryStretchy:SetHide(false);
		Controls.SecondaryButton:SetHide(false);
		Controls.SecondaryButton:SetDisabled(numSecondaryActions == 0 and numSecondaryAActions == 0);
	else
		Controls.PrimaryStack:SetHide(true);
		Controls.PrimaryStretchy:SetHide(true);
		Controls.SecondaryButton:SetHide(true);
	end

	if (numSecondaryActions == 0 and numSecondaryAActions == 0) then
		Controls.SecondaryStretchy:SetHide(true);
	end
	if numSecondaryActions == 0 and (Controls.SecondaryAStack or numSecondaryAActions == 0) then
		Controls.SecondaryStack:SetHide(true);
	elseif g_SecondaryOpen then
		Controls.SecondaryStack:SetHide(false);
	end
	Controls.SecondaryStack:CalculateSize();
	Controls.SecondaryStack:ReprocessAnchoring();
	stackSize = Controls.SecondaryStack:GetSize();
	stretchySize = Controls.SecondaryStretchy:GetSize();
	local extraHeight = 0
	if Controls.SecondaryAStack then
		Controls.SecondaryAStack:SetHide(numSecondaryAActions == 0 or not g_SecondaryOpen)
		Controls.SecondaryAStack:CalculateSize()
		Controls.SecondaryAStack:ReprocessAnchoring()
		extraHeight = Controls.SecondaryAStack:GetSize().y
		Controls.SecondaryAStack:SetOffsetY(Controls.SecondaryStack:GetOffsetY() + stackSize.y + 2)
	end
	Controls.SecondaryStretchy:SetSizeVal(stretchySize.x, extraHeight + stackSize.y + 290);

	--Controls.BuildStack:CalculateSize();
	--Controls.BuildStack:ReprocessAnchoring();
	if numBuildActions > 0 or hasPromotion then
		Controls.WorkerActionPanel:SetHide(false);
		g_bWorkerActionPanelOpen = true;
		stackSize = Controls.WorkerActionPanel:GetSize();
		local rbOffset = 0;
		if recommendedBuild then
			rbOffset = 60;
			if OptionsManager.GetSmallUIAssets() and not UI.IsTouchScreenEnabled() then
				rbOffset = 60;
			end
			Controls.RecommendedActionDivider:SetHide(false);
			Controls.RecommendedActionButton:SetHide(false);
		else
			rbOffset = 0;
			Controls.RecommendedActionDivider:SetHide(true);
			Controls.RecommendedActionButton:SetHide(true);
		end
		if hasPromotion then
			Controls.WorkerText:SetHide(true);
			Controls.PromotionText:SetHide(false);
			Controls.PromotionAnimation:SetHide(false);
			Controls.EditButton:SetHide(false);
		else
			Controls.WorkerText:SetHide(false);
			Controls.PromotionText:SetHide(true);
			Controls.PromotionAnimation:SetHide(true);
			Controls.EditButton:SetHide(true);
		end
		Controls.WorkerActionPanel:SetSizeVal(stackSize.x,
			math.floor((numBuildActions - 1) / numberOfButtonsPerRow) * buttonSize + buttonPadding + buttonOffsetY + rbOffset +
			workerPanelSizeOffsetY);
	else
		Controls.WorkerActionPanel:SetHide(true);
		g_bWorkerActionPanelOpen = false;
	end

	if Controls.RiverSiteButton then Controls.RiverSiteButton:SetHide(true) end
	local buildType = unit:GetBuildType();
	if (buildType ~= -1) then -- this is a worker who is actively building something
		local thisBuild = GameInfo.Builds[buildType];
		--print("thisBuild.Type:"..tostring(thisBuild.Type));
		local civilianUnitStr = Locale.ConvertTextKey(thisBuild.Description);
		local targetIndex = unit:GetBuildType(1)
		local site = targetIndex >= 0 and Map.GetPlotByIndex(targetIndex) or unit:GetPlot()
		local remote = site:GetPlotIndex() ~= unit:GetPlot():GetPlotIndex()
		local iTurnsLeft = site:GetBuildTurnsLeft(buildType, unit:GetOwner(), 0, 0) + 1
		local percent
		if remote then
			if unit:MovesLeft() <= 0 then iTurnsLeft = math.max(1, iTurnsLeft - 1) end
			local total = site:GetBuildTime(buildType, unit:GetOwner())
			percent = math.min(1, site:GetBuildProgress(buildType) / math.max(1, total))
			civilianUnitStr = civilianUnitStr .. " " .. math.floor(100 * percent) .. "%"
			local coords = " (" .. site:GetX() .. ", " .. site:GetY() .. ")"
			if Controls.RiverSiteButton then
				Controls.RiverSiteButton:SetHide(false)
				Controls.RiverSiteButton:SetToolTipString(Locale.ConvertTextKey("TXT_KEY_SPGR_LOCATE") .. coords)
			else
				civilianUnitStr = civilianUnitStr .. coords
			end
		else
			local total = math.max(1, site:GetBuildTurnsTotal(buildType))
			percent = math.max(0, (total - (iTurnsLeft - 1)) / total)
		end
		if (iTurnsLeft < 4000 and iTurnsLeft > 0) then
			civilianUnitStr = civilianUnitStr .. " (" .. tostring(iTurnsLeft) .. ")";
		end
		IconHookup(thisBuild.IconIndex, 45, thisBuild.IconAtlas, Controls.WorkerProgressIcon);
		Controls.WorkerProgressLabel:SetText(civilianUnitStr);
		Controls.WorkerProgressLabel:SetToolTipString(civilianUnitStr);
		Controls.WorkerProgressBar:SetPercent(percent);
		Controls.WorkerProgressIconFrame:SetHide(false);
		Controls.WorkerProgressFrame:SetHide(false);
	else
		Controls.WorkerProgressIconFrame:SetHide(true);
		Controls.WorkerProgressFrame:SetHide(true);
	end

	Controls.PromotionStack:CalculateSize();
	Controls.PromotionStack:ReprocessAnchoring();
end

local defaultErrorTextureSheet = "TechAtlasSmall.dds";
local nullOffset = Vector2(0, 0);

--------------------------------------------------------------------------------
-- Refresh unit portrait and name
--------------------------------------------------------------------------------
function UpdateUnitPortrait(unit)
	local name;
	if (unit:IsGreatPerson()) or unit:GetUnitCombatType() == GameInfoTypes.UNITCOMBAT_MAGICALGIRL then
		name = unit:GetNameNoDesc();
		if (name == nil or #name == 0) then
			name = unit:GetName();
		end
	else
		name = unit:GetName();
	end

	name = Locale.ToUpper(name);

	--local name = unit:GetNameKey();
	local convertedKey = Locale.ConvertTextKey(name);
	convertedKey = Locale.ToUpper(convertedKey);

	Controls.UnitName:SetText(convertedKey);
	Controls.UnitName:SetFontByName("TwCenMT24");

	local name_length = Controls.UnitName:GetSizeVal();
	local box_length = Controls.UnitNameButton:GetSizeVal();

	if (name_length > (box_length - 50)) then
		Controls.UnitName:SetFontByName("TwCenMT20");
	end

	name_length = Controls.UnitName:GetSizeVal();

	if (name_length > (box_length - 50)) then
		Controls.UnitName:SetFontByName("TwCenMT14");
	end

	-- Tool tip
	local strToolTip = Locale.ConvertTextKey("TXT_KEY_CURRENTLY_SELECTED_UNIT");

	if unit:IsCombatUnit() or unit:GetDomainType() == DomainTypes.DOMAIN_AIR then
		local iExperience = unit:GetExperience();

		local iLevel = unit:GetLevel();
		local iExperienceNeeded = unit:ExperienceNeeded();
		local xpString = Locale.ConvertTextKey("TXT_KEY_UNIT_EXPERIENCE_INFO", iLevel, iExperience, iExperienceNeeded);
		Controls.XPMeter:SetToolTipString(xpString);
		Controls.XPMeter:SetPercent(iExperience / iExperienceNeeded);

		if (iExperience > 0) then
			strToolTip = strToolTip .. "[NEWLINE][NEWLINE]" .. xpString;
		end
		Controls.XPFrame:SetHide(false);
	else
		Controls.XPFrame:SetHide(true);
	end

	Controls.UnitPortrait:SetToolTipString(strToolTip);

	local thisUnitInfo = GameInfo.Units[unit:GetUnitType()];
	local flagOffset, flagAtlas = UI.GetUnitFlagIcon(unit);
	local textureOffset, textureAtlas = IconLookup(flagOffset, 32, flagAtlas);
	Controls.UnitIcon:SetTexture(textureAtlas);
	Controls.UnitIconShadow:SetTexture(textureAtlas);
	Controls.UnitIcon:SetTextureOffset(textureOffset);
	Controls.UnitIconShadow:SetTextureOffset(textureOffset);

	local pPlayer = Players[unit:GetOwner()];
	if (pPlayer ~= nil) then
		local iconColor, flagColor = pPlayer:GetPlayerColors();

		if (pPlayer:IsMinorCiv()) then
			flagColor, iconColor = flagColor, iconColor;
		end

		Controls.UnitIcon:SetColor(iconColor);
		Controls.UnitIconBackground:SetColor(flagColor);
	end

	local portraitOffset, portraitAtlas = UI.GetUnitPortraitIcon(unit);
	textureOffset, textureAtlas = IconLookup(portraitOffset, unitPortraitSize, portraitAtlas);
	if textureOffset == nil then
		textureOffset = nullOffset;
		textureAtlas = defaultErrorTextureSheet;
	end
	Controls.UnitPortrait:SetTexture(textureAtlas);
	Controls.UnitPortrait:SetTextureOffset(textureOffset);

	--These controls are potentially hidden if the previous selection was a city.
	Controls.UnitTypeFrame:SetHide(false);
	Controls.CycleLeft:SetHide(false);
	Controls.CycleRight:SetHide(false);
	Controls.UnitMovementBox:SetHide(false);

end

function UpdateCityPortrait(city)
	local name = city:GetName();
	name = Locale.ToUpper(name);
	--local name = unit:GetNameKey();
	local convertedKey = Locale.ConvertTextKey(name);
	convertedKey = Locale.ToUpper(convertedKey);

	Controls.UnitName:SetText(convertedKey);
	Controls.UnitName:SetFontByName("TwCenMT24");

	local name_length = Controls.UnitName:GetSizeVal();
	local box_length = Controls.UnitNameButton:GetSizeVal();

	if (name_length > (box_length - 50)) then
		Controls.UnitName:SetFontByName("TwCenMT20");
	end

	name_length = Controls.UnitName:GetSizeVal();

	if (name_length > (box_length - 50)) then
		Controls.UnitName:SetFontByName("TwCenMT14");
	end

	Controls.UnitPortrait:SetToolTipString(nil);

	local textureOffset, textureAtlas = IconLookup(0, unitPortraitSize, "CITY_ATLAS");
	if textureOffset == nil then
		textureOffset = nullOffset;
		textureAtlas = defaultErrorTextureSheet;
	end
	Controls.UnitPortrait:SetTexture(textureAtlas);
	Controls.UnitPortrait:SetTextureOffset(textureOffset);


	--Hide various aspects of Unit Panel since they don't apply to the city.
	--Clear promotions
	g_EarnedPromotionIM:ResetInstances();

	-------------------------SP Two Rows of Promotions-----------------------------------------------
	g_EarnedPromotionIM2:ResetInstances();
	-------------------------SP Two Rows of Promotions END-----------------------------------------------

	Controls.UnitTypeFrame:SetHide(true);
	Controls.CycleLeft:SetHide(true);
	Controls.CycleRight:SetHide(true);
	Controls.XPFrame:SetHide(true);
	Controls.SecondaryButton:SetHide(true);
	Controls.UnitMovementBox:SetHide(true);
	Controls.UnitStrengthBox:SetHide(true);
	Controls.UnitRangedAttackBox:SetHide(true);
	Controls.WorkerActionPanel:SetHide(true);
	Controls.PrimaryStack:SetHide(true);
	Controls.PrimaryStretchy:SetHide(true);
	Controls.SecondaryStack:SetHide(true);
	if Controls.SecondaryAStack then Controls.SecondaryAStack:SetHide(true) end
	Controls.SecondaryStretchy:SetHide(true);
	Controls.SecondaryImageOpen:SetHide(false);
	Controls.SecondaryImageClosed:SetHide(true);
	Controls.WorkerProgressIconFrame:SetHide(true);
	Controls.WorkerProgressFrame:SetHide(true);
	g_bWorkerActionPanelOpen = false;
	g_PromotionsOpen = false;
	g_SecondaryOpen = false;
end

--------------------------------------------------------------------------------
-- Refresh unit promotions
--------------------------------------------------------------------------------
function UpdateUnitPromotions(unit)

	g_EarnedPromotionIM:ResetInstances();

	-------------------------SP Two Rows of Promotions-----------------------------------------------
	g_EarnedPromotionIM2:ResetInstances();
	-------------------------SP Two Rows of Promotions END-----------------------------------------------

	local controlTable;

	--For each avail promotion, display the icon
	for unitPromotion in GameInfo.UnitPromotions() do
		local unitPromotionID = unitPromotion.ID;
		if (unit:IsHasPromotion(unitPromotionID) and not unit:IsTrade()  and unitPromotion.ShowInUnitPanel ~= 0  ) then
			-------------------------SP Two Rows of Promotions-----------------------------------------------
			if unitPromotion.PediaType == "PEDIA_ATTRIBUTES" or unitPromotion.PediaType == "PEDIA_SHARED"
			then
				controlTable = g_EarnedPromotionIM:GetInstance();
			else
				controlTable = g_EarnedPromotionIM2:GetInstance();
			end
			-------------------------SP Two Rows of Promotions END-------------------------------------------
			IconHookup(unitPromotion.PortraitIndex, 32, unitPromotion.IconAtlas, controlTable.UnitPromotionImage);

			-- Tooltip
			local strToolTip = Locale.ConvertTextKey(unitPromotion.Description);
			strToolTip = strToolTip .. "[NEWLINE][NEWLINE]" .. Locale.ConvertTextKey(unitPromotion.Help)
			controlTable.UnitPromotionImage:SetToolTipString(strToolTip);
		end
	end
end

---------------------------------------------------
---- Promotion Help
---------------------------------------------------
--function PromotionHelpOpen(iPromotionID)
--local pPromotionInfo = GameInfo.UnitPromotions[iPromotionID];
--local promotionHelp = Locale.ConvertTextKey(pPromotionInfo.Description);
--Controls.HelpText:SetText(promotionHelp);
--end

--------------------------------------------------------------------------------
-- Refresh unit stats
--------------------------------------------------------------------------------
function UpdateUnitStats(unit)

	-- update the background image (update this if we get icons for the minors)
	local civType = unit:GetCivilizationType();
	local civInfo = GameInfo.Civilizations[civType];
	local civPortraitIndex = civInfo.PortraitIndex;
	if civPortraitIndex < 0 or civPortraitIndex > 21 then
		civPortraitIndex = 22;
	end

	IconHookup(civPortraitIndex, 128, civInfo.IconAtlas, Controls.BackgroundCivSymbol);

	-- Movement
	if unit:GetDomainType() == DomainTypes.DOMAIN_AIR then
		local iRange = unit:Range();
		local szMoveStr = iRange .. " [ICON_MOVES]";
		Controls.UnitStatMovement:SetText(szMoveStr);
		Controls.UnitStatNameMovement:LocalizeAndSetText("TXT_KEY_UPANEL_RANGEMOVEMENT");

		local rebaseRange = iRange * GameDefines.AIR_UNIT_REBASE_RANGE_MULTIPLIER;
		rebaseRange = rebaseRange / 100;

		szMoveStr = Locale.ConvertTextKey("TXT_KEY_UPANEL_UNIT_MAY_STRIKE_REBASE", iRange, rebaseRange);
		Controls.UnitStatNameMovement:SetToolTipString(szMoveStr);
		Controls.UnitStatMovement:SetToolTipString(szMoveStr);

	else
		local move_denominator = GameDefines["MOVE_DENOMINATOR"];
		local moves_left = unit:MovesLeft() / move_denominator;
		local max_moves = unit:MaxMoves() / move_denominator;
		local ignore_terrain = unit:IgnoreTerrainCost() and "*" or " ";
		local szMoveStr = math.floor(moves_left) .. "/" .. math.floor(max_moves) .. ignore_terrain .. "[ICON_MOVES]";

		Controls.UnitStatMovement:SetText(szMoveStr);

		szMoveStr = Locale.ConvertTextKey("TXT_KEY_UPANEL_UNIT_MAY_MOVE", moves_left);
		Controls.UnitStatNameMovement:LocalizeAndSetText("TXT_KEY_UPANEL_MOVEMENT");
		Controls.UnitStatNameMovement:SetToolTipString(szMoveStr);
		Controls.UnitStatMovement:SetToolTipString(szMoveStr);
	end

	-- Strength
	local strength = 0;
	local range    = 0;
	if (unit:GetDomainType() == DomainTypes.DOMAIN_AIR) then
		strength = unit:GetBaseRangedCombatStrength();
		range    = unit:Range();
	elseif (not unit:IsEmbarked()) then
		strength = unit:GetBaseCombatStrength();
	end
	if (strength > 0) then
		strength = (range > 0 and strength .. " [ICON_RANGE_STRENGTH]" .. range) or strength .. " [ICON_STRENGTH]";
		Controls.UnitStrengthBox:SetHide(false);
		Controls.UnitStatStrength:SetText(strength);
		local strengthTT = Locale.ConvertTextKey("TXT_KEY_UPANEL_STRENGTH_TT");
		Controls.UnitStatStrength:SetToolTipString(strengthTT);
		Controls.UnitStatNameStrength:SetToolTipString(strengthTT);
		-- Religious units
	elseif (unit:GetSpreadsLeft() > 0) then
		strength = math.floor(unit:GetConversionStrength() / GameDefines["RELIGION_MISSIONARY_PRESSURE_MULTIPLIER"]) ..
			" [ICON_PEACE]";
		Controls.UnitStrengthBox:SetHide(false);
		Controls.UnitStatStrength:SetText(strength);
		local strengthTT = Locale.ConvertTextKey("TXT_KEY_UPANEL_RELIGIOUS_STRENGTH_TT");
		Controls.UnitStatStrength:SetToolTipString(strengthTT);
		Controls.UnitStatNameStrength:SetToolTipString(strengthTT);
	elseif bIsBNW == true then
		if (unit:GetTourismBlastStrength() > 0) then
			strength = unit:GetTourismBlastStrength() .. " [ICON_TOURISM]";
			Controls.UnitStrengthBox:SetHide(false);
			Controls.UnitStatStrength:SetText(strength);
			local strengthTT = Locale.ConvertTextKey("TXT_KEY_UPANEL_TOURISM_STRENGTH_TT");
			Controls.UnitStatStrength:SetToolTipString(strengthTT);
			Controls.UnitStatNameStrength:SetToolTipString(strengthTT);
		else
			Controls.UnitStrengthBox:SetHide(true);
		end
	else
		Controls.UnitStrengthBox:SetHide(true);
	end

	-- Ranged Strength
	local iRangedStrength = 0;
	if (unit:GetDomainType() ~= DomainTypes.DOMAIN_AIR) then
		iRangedStrength = unit:GetBaseRangedCombatStrength();
	else
		iRangedStrength = 0;
	end
	if (iRangedStrength > 0) then
		local ignore_LOS = unit:IsRangeAttackIgnoreLOS() and "*" or "";
		local szRangedStrength = iRangedStrength .. "[ICON_RANGE_STRENGTH]" .. unit:Range() .. ignore_LOS;
		Controls.UnitRangedAttackBox:SetHide(false);
		local rangeStrengthStr = Locale.ConvertTextKey("TXT_KEY_UPANEL_RANGED_ATTACK");
		Controls.UnitStatNameRangedAttack:SetText(rangeStrengthStr);
		Controls.UnitStatRangedAttack:SetText(szRangedStrength);
		local rangeStrengthTT = Locale.ConvertTextKey("TXT_KEY_UPANEL_RANGED_ATTACK_TT");
		Controls.UnitStatRangedAttack:SetToolTipString(rangeStrengthTT);
		Controls.UnitStatNameRangedAttack:SetToolTipString(rangeStrengthTT);
		-- Religious unit
	elseif (unit:GetSpreadsLeft() > 0 and GameInfo.Units[unit:GetUnitType()].SpreadReligion) then
		iRangedStrength = unit:GetSpreadsLeft() .. "      ";
		Controls.UnitRangedAttackBox:SetHide(false);
		local rangeStrengthStr = Locale.ConvertTextKey("TXT_KEY_UPANEL_SPREAD_RELIGION_USES");
		Controls.UnitStatNameRangedAttack:SetText(rangeStrengthStr);
		Controls.UnitStatRangedAttack:SetText(iRangedStrength);
		local rangeStrengthTT = Locale.ConvertTextKey("TXT_KEY_UPANEL_SPREAD_RELIGION_USES_TT");
		Controls.UnitStatRangedAttack:SetToolTipString(rangeStrengthTT);
		Controls.UnitStatNameRangedAttack:SetToolTipString(rangeStrengthTT);
	elseif (GameInfo.Units[unit:GetUnitType()].RemoveHeresy) then
		iRangedStrength = 1;
		Controls.UnitRangedAttackBox:SetHide(false);
		local rangeStrengthStr = Locale.ConvertTextKey("TXT_KEY_UPANEL_REMOVE_HERESY_USES");
		Controls.UnitStatNameRangedAttack:SetText(rangeStrengthStr);
		Controls.UnitStatRangedAttack:SetText(iRangedStrength);
		local rangeStrengthTT = Locale.ConvertTextKey("TXT_KEY_UPANEL_REMOVE_HERESY_USES_TT");
		Controls.UnitStatRangedAttack:SetToolTipString(rangeStrengthTT);
		Controls.UnitStatNameRangedAttack:SetToolTipString(rangeStrengthTT);
	elseif (unit:CargoSpace() > 0) and bIsBNW == true then
		Controls.UnitRangedAttackBox:SetHide(false);
		local rangeStrengthStr = Locale.ConvertTextKey("TXT_KEY_UPANEL_CARGO_CAPACITY");
		Controls.UnitStatNameRangedAttack:SetText(rangeStrengthStr);
		Controls.UnitStatRangedAttack:SetText(unit:CargoSpace() .. "     ");
		local rangeStrengthTT = Locale.ConvertTextKey("TXT_KEY_UPANEL_CARGO_CAPACITY_TT", unit:GetName());
		Controls.UnitStatRangedAttack:SetToolTipString(rangeStrengthTT);
		Controls.UnitStatNameRangedAttack:SetToolTipString(rangeStrengthTT);
	else
		Controls.UnitRangedAttackBox:SetHide(true);
	end

end

--------------------------------------------------------------------------------
-- Refresh unit health bar
--------------------------------------------------------------------------------
function UpdateUnitHealthBar(unit)
	-- note that this doesn't use the bar type
	local damage = unit:GetDamage();
	if damage == 0 then
		Controls.HealthBar:SetHide(true);
	else
		local MaxDamage = unit:GetMaxHitPoints();
		local healthPercent = 1.0 - (damage / MaxDamage);
		local healthTimes100 = math.floor(100 * healthPercent + 0.5);
		local barSize = { x = 9, y = math.floor(153 * healthPercent) };
		if healthTimes100 <= 33 then
			Controls.RedBar:SetSize(barSize);
			Controls.RedAnim:SetSize(barSize);
			Controls.GreenBar:SetHide(true);
			Controls.YellowBar:SetHide(true);
			Controls.RedBar:SetHide(false);
		elseif healthTimes100 <= 66 then
			Controls.YellowBar:SetSize(barSize);
			Controls.GreenBar:SetHide(true);
			Controls.YellowBar:SetHide(false);
			Controls.RedBar:SetHide(true);
		else
			Controls.GreenBar:SetSize(barSize);
			Controls.GreenBar:SetHide(false);
			Controls.YellowBar:SetHide(true);
			Controls.RedBar:SetHide(true);
		end

		Controls.HealthBar:SetToolTipString(Locale.ConvertTextKey("TXT_KEY_UPANEL_SET_HITPOINTS_TT", (MaxDamage - damage),
			MaxDamage));
		--Controls.HealthBar:SetToolTipString(healthPercent.." Hit Points");

		Controls.HealthBar:SetSizeY(157);
		Controls.HealthBar:SetHide(false);
	end
end

--------------------------------------------------------------------------------
-- Event Handlers
--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
-- CycleLeft clicked event handler
--------------------------------------------------------------------------------
function OnCycleLeftClicked()
	-- Cycle to next selection.
	Game.CycleUnits(true, true, false);
end

Controls.CycleLeft:RegisterCallback(Mouse.eLClick, OnCycleLeftClicked);


--------------------------------------------------------------------------------
-- CycleRight clicked event handler
--------------------------------------------------------------------------------
function OnCycleRightClicked()
	-- Cycle to previous selection.
	Game.CycleUnits(true, false, false);
end

Controls.CycleRight:RegisterCallback(Mouse.eLClick, OnCycleRightClicked);

--------------------------------------------------------------------------------
-- Unit Name clicked event handler
--------------------------------------------------------------------------------
function OnUnitNameClicked()
	-- go to this unit
	UI.LookAtSelectionPlot(0);
end

Controls.UnitNameButton:RegisterCallback(Mouse.eLClick, OnUnitNameClicked);
Controls.UnitPortraitButton:RegisterCallback(Mouse.eLClick, OnUnitNameClicked);

-- Alternate HUD layouts can supply an older UnitPanel.xml without the overlay.
local function LocateRiverSite()
	local unit = UI.GetHeadSelectedUnit()
	if not unit or unit:GetOwner() ~= Game.GetActivePlayer() or unit:GetBuildType() < 0 then return end
	local index = unit:GetBuildType(1)
	local plot = index >= 0 and Map.GetPlotByIndex(index)
	if plot and index ~= unit:GetPlot():GetPlotIndex() then UI.LookAt(plot, 0) end
end
if Controls.RiverSiteButton then
	Controls.RiverSiteButton:RegisterCallback(Mouse.eLClick, LocateRiverSite)
end



function OnUnitRClicked()
	local unit = UI.GetHeadSelectedUnit();
	if unit then

		-- search by name
		local unitInfo = GameInfo.Units[unit:GetUnitType()]; local searchString = (unitInfo and unitInfo.Description) or unit:GetNameKey();
		Events.SearchForPediaEntry(searchString);
	end
end

Controls.UnitPortraitButton:RegisterCallback(Mouse.eRClick, OnUnitRClicked);

--------------------------------------------------------------------------------
-- InfoPane is now dirty.
--------------------------------------------------------------------------------
function OnInfoPaneDirty()

	-- Retrieve the currently selected unit.
	local unit = UI.GetHeadSelectedUnit();
	local name = unit and unit:GetNameKey() or "unit is nil";
	local convertedKey = Locale.ConvertTextKey(name);

	local unitID = unit and unit:GetID() or -1;
	-- Unit is different than last unit.
	if (unitID ~= g_lastUnitID) then
		local playerID = Game.GetActivePlayer();
		local unitPosition = {
			x = unit and unit:GetX() or 0,
			y = unit and unit:GetY() or 0,
		};
		local hexPosition = ToHexFromGrid(unitPosition);

		if (g_lastUnitID ~= -1) then
			Events.UnitSelectionChanged(playerID, g_lastUnitID, 0, 0, 0, false, false);
		end

		if (unitID ~= -1) then
			Events.UnitSelectionChanged(playerID, unitID, hexPosition.x, hexPosition.y, 0, true, false);
		end

		g_SecondaryOpen = false;
		Controls.PrimaryStack:SetHide(true);
		Controls.PrimaryStretchy:SetHide(true);
		Controls.SecondaryStack:SetHide(true);
		if Controls.SecondaryAStack then Controls.SecondaryAStack:SetHide(true) end
		Controls.SecondaryStretchy:SetHide(true);
		Controls.SecondaryImageOpen:SetHide(false);
		Controls.SecondaryImageClosed:SetHide(true);
		Controls.SecondaryButton:SetToolTipString(Locale.ConvertTextKey("TXT_KEY_SECONDARY_C_TEXT"));
	end
	g_lastUnitID = unitID;

	if (unit ~= nil) then
		UpdateUnitActions(unit);
		UpdateUnitPortrait(unit);
		UpdateUnitPromotions(unit);
		UpdateUnitStats(unit);
		UpdateUnitHealthBar(unit);
		ContextPtr:SetHide(false);
	else
		-- Attempt to show currently selected city.
		local city = UI.GetHeadSelectedCity();
		if (city ~= nil) then

			UpdateCityPortrait(city);

			ContextPtr:SetHide(false);
		else
			ContextPtr:SetHide(true);
		end

	end

end

Events.SerialEventUnitInfoDirty.Add(OnInfoPaneDirty);


local g_iPortraitSize = 256;

--------------------------------------------------------------------------------
-- UnitAction<idx> was clicked.
--------------------------------------------------------------------------------
local function RiverBlockedReason(unit, site, build)
	local tech = build.PrereqTech and GameInfo.Technologies[build.PrereqTech]
	if tech and not Teams[Game.GetActiveTeam()]:GetTeamTechs():HasTech(tech.ID) then
		return Locale.ConvertTextKey("TXT_KEY_SPGR_NEED_TECH") .. " " .. Locale.ConvertTextKey(tech.Description)
	end
	for d = -1, 5 do
		local p = d < 0 and site or Map.PlotDirection(site:GetX(), site:GetY(), d)
		if p and p:IsVisible(Game.GetActiveTeam(), false) then
			for j = 0, p:GetNumUnits() - 1 do
				local other = p:GetUnit(j)
				if other and other:GetOwner() == unit:GetOwner() and other:GetID() ~= unit:GetID()
					and other:GetBuildType() >= 0 and other:GetBuildType() ~= build.ID
					and other:GetBuildType(1) == site:GetPlotIndex() then
					return Locale.ConvertTextKey("TXT_KEY_SPGR_CONFLICT")
				end
			end
		end
	end
	local reason = site.GetRiverBuildPreview and site:GetRiverBuildPreview(build.ID, false)
	if reason then return Locale.ConvertTextKey(reason) end
	if unit:CanBuild(site, build.ID, 0, 0, 1) then return Locale.ConvertTextKey("TXT_KEY_SPGR_FUNDS") end
	return Locale.ConvertTextKey("TXT_KEY_SPGR_INVALID")
end

local function WaterworkPreview(site, build)
	if not build then return end
	local repair = build.Repair == true or build.Repair == 1
	local imp = build.ImprovementType and GameInfo.Improvements[build.ImprovementType]
	if repair then
		if not site.GetSuppliedWaterworkYields or not site:IsImprovementPillaged() then return end
		local kind = site:GetImprovementType()
		imp = kind >= 0 and GameInfo.Improvements[kind]
		if not imp or (imp.RiverWaterwork ~= 1 and imp.RiverWaterwork ~= 2) then return end
	end
	if not imp then return end
	local role = tonumber(imp.RiverWaterwork) or 0
	if role == 0 and imp.Type ~= "IMPROVEMENT_SPGR_DAM" then return end
	local owner = Game.GetActivePlayer()
	if site:GetOwner() ~= owner or not site:IsVisible(Game.GetActiveTeam(), false) then return end
	local function label(key, ...)
		return Locale.ConvertTextKey("TXT_KEY_SPGR_PREVIEW_" .. key, ...)
	end
	local oldID = site:GetImprovementType()
	local old = oldID >= 0 and GameInfo.Improvements[oldID]
	local repairSupply = 0
	if repair and role == 2 then
		for dir = 0, 5 do
			local p = Map.PlotDirection(site:GetX(), site:GetY(), dir)
			if p and p:IsVisible(Game.GetActiveTeam(), false) and p:GetOwner() == owner and p:IsWaterworkSupplied() then
				repairSupply = select(4, site:GetSuppliedWaterworkYields(0)) or 0
				break
			end
		end
	end
	local before, after = {}, {}
	for y = 0, YieldTypes.NUM_YIELD_TYPES - 1 do
		local current = site:CalculateYield(y)
		local projected = site:GetYieldWithBuild(build.ID, y, false, owner)
		if y == YieldTypes.YIELD_PRODUCTION then projected = projected + repairSupply end
		if current ~= projected then
			local icon = GameInfo.Yields[y].IconString
			before[#before+1] = current .. icon
			after[#after+1] = projected .. icon
		end
	end
	local lines = {}
	if old and not repair then lines[#lines+1] = label("REPLACE") .. " " .. Locale.ConvertTextKey(old.Description) end
	local delta = #before > 0 and (table.concat(before, " ") .. " > " .. table.concat(after, " ")) or label("SAME")
	lines[#lines+1] = label(role == 4 and "CANAL" or "TILE") .. " " .. delta
	lines[#lines+1] = label("COST") .. " " .. (old and old.GoldMaintenance or 0) .. " > " .. (imp.GoldMaintenance or 0) .. "[ICON_GOLD]"
	if (role == 1 or role == 2) and site.GetWaterworkAdjacency then
		local all, used = {0,0,0}, {0,0,0}
		local count, worked = 0, 0
		-- One queue per candidate. Merge overlapping recipients before asking
		-- the DLL for marginal yields, including shared farms and city tiles.
		local queue, seen, recipients = {site}, {[site:GetPlotIndex()]=true}, {}
		local head, supplied = 1, role == 1
		while head <= #queue do
			local source = queue[head]
			local mask = head == 1 and role or 2
			for dir = 0, 5 do
				local p = Map.PlotDirection(source:GetX(), source:GetY(), dir)
				if p and p:IsVisible(Game.GetActiveTeam(), false) and p:GetOwner() == owner then
					local index = p:GetPlotIndex()
					if index ~= site:GetPlotIndex() then
						local entry = recipients[index] or {plot=p, mask=mask}
						recipients[index] = entry
						if entry.mask ~= mask then entry.mask = 3 end
						if site.GetSuppliedWaterworkYields and not seen[index] then
							seen[index] = true
							local kind = p:GetImprovementType()
							local info = kind >= 0 and GameInfo.Improvements[kind]
							local neighbor = info and tonumber(info.RiverWaterwork)
							if (neighbor == 1 or neighbor == 2) and not p:IsImprovementPillaged() then
								if p:IsWaterworkSupplied() then
									supplied = true
								elseif neighbor == 2 then
									entry.restored = true
									queue[#queue+1] = p
								end
							end
						end
					end
				end
			end
			head = head + 1
		end
		if repair and not supplied then
			lines[#lines+1] = label("NOFEED")
			return "[NEWLINE]    " .. table.concat(lines, "[NEWLINE]    ")
		end
		for _, entry in pairs(recipients) do
			local p = entry.plot
			local food, production, gold, restored
			if site.GetSuppliedWaterworkYields then
				food, production, gold, restored = p:GetSuppliedWaterworkYields(entry.mask)
				if entry.restored and restored then production = production + restored end
			else
				food, production, gold = p:GetWaterworkAdjacency(build.ID)
			end
			if food and food + production + gold > 0 then
				local city = p:GetWorkingCity()
				local active = p:IsCity() or (city and city:GetOwner() == owner and city:IsWorkingPlot(p))
				count = count + 1
				if active then worked = worked + 1 end
				for i, value in ipairs({food, production, gold}) do
					all[i] = all[i] + value
					if active then used[i] = used[i] + value end
				end
			end
		end
		if #queue > 1 then lines[#lines+1] = label("RESTORED", #queue-1) end
		local function gains(values)
			local parts = {}
			for i, icon in ipairs({"[ICON_FOOD]", "[ICON_PRODUCTION]", "[ICON_GOLD]"}) do
				if values[i] > 0 then parts[#parts+1] = "+" .. values[i] .. icon end
			end
			return table.concat(parts, " ")
		end
		lines[#lines+1] = label(#queue > 1 and "NETWORK" or "ADJ", count) .. " " .. gains(all)
		if count > 0 then lines[#lines+1] = label("USED", worked) .. " " .. gains(used) end
	end
	return "[NEWLINE]    " .. table.concat(lines, "[NEWLINE]    ")
end

local function RiverSiteLine(unit, site, build, blocked)
	local line = "[NEWLINE][ICON_BULLET](" .. site:GetX() .. ", " .. site:GetY() .. ") "
	if blocked then return line .. "[COLOR_WARNING_TEXT]" .. RiverBlockedReason(unit, site, build) .. "[ENDCOLOR]" end
	local oldID = site:GetRevealedImprovementType(Game.GetActiveTeam(), false)
	local old = oldID >= 0 and GameInfo.Improvements[oldID]
	local target = build.ImprovementType and GameInfo.Improvements[build.ImprovementType]
	if old then line = line .. Locale.ConvertTextKey(old.Description) .. (target and " > " or "") end
	if target then line = line .. Locale.ConvertTextKey(target.Description) end
	local extra = 0
	if unit:GetBuildType() ~= build.ID or unit:GetBuildType(1) ~= site:GetPlotIndex() then extra = unit:WorkRate(true, build.ID) end
	-- CvUnit::build applies two work ticks only when starting at zero.
	local now = site:GetBuildProgress(build.ID) == 0 and extra * 2 or extra
	local turns = site:GetBuildTurnsLeft(build.ID, unit:GetOwner(), now, extra)
	if turns < 4000 then line = line .. " · " .. Locale.ConvertTextKey("TXT_KEY_BUILD_NUM_TURNS", turns + 1) end
	local estimate = WaterworkPreview(site, build)
	if estimate then return line .. estimate end
	if site.GetRiverBuildPreview then
		local _, gross = site:GetRiverBuildPreview(build.ID, true)
		if gross then
			local upkeep = (target or old).GoldMaintenance or 0
			line = line .. "[NEWLINE]    " .. Locale.ConvertTextKey("TXT_KEY_SPGR_ESTIMATE") .. " " ..
				tostring(gross/100) .. "[ICON_GOLD] - " .. upkeep .. "[ICON_GOLD] = " .. tostring((gross - upkeep*100)/100) .. "[ICON_GOLD]"
		end
	end
	return line
end

function OnUnitActionClicked(action)
	if bOkayToProcess then
		if (GameInfoActions[action].SubType == ActionSubTypes.ACTIONSUBTYPE_PROMOTION) then
			Events.AudioPlay2DSound("AS2D_INTERFACE_UNIT_PROMOTION");
		end
		local info = GameInfoActions[action]
		local unit = UI.GetHeadSelectedUnit()
		local sites, blocked, byPlot, stale = ActionSites(unit, action)
		if stale then return end
		if sites then
			local lines = {}
			local build = GameInfo.Builds[info.MissionData]
			for _, index in ipairs(sites) do
				lines[index] = RiverSiteLine(unit, Map.GetPlotByIndex(index), byPlot and GameInfo.Builds[byPlot[index]] or build, false)
			end
			for _, index in ipairs(blocked or {}) do
				lines[index] = RiverSiteLine(unit, Map.GetPlotByIndex(index), build, true)
			end
			LuaEvents.SPGRChooseBuild(info.MissionData, sites, lines, byPlot)
			return
		end
		LuaEvents.SPGRStopBuildSelection()
		if not blocked then Game.HandleAction(action) end
	end
end

function OnActivePlayerTurnEnd()
	bOkayToProcess = false;
end

Events.ActivePlayerTurnEnd.Add(OnActivePlayerTurnEnd);

function OnActivePlayerTurnStart()
	bOkayToProcess = true;
end

Events.ActivePlayerTurnStart.Add(OnActivePlayerTurnStart);

-------------------------------------------------
-------------------------------------------------
function OnEditNameClick()

	if UI.GetHeadSelectedUnit() then
		local popupInfo = {
			Type = ButtonPopupTypes.BUTTONPOPUP_RENAME_UNIT,
			Data1 = UI.GetHeadSelectedUnit():GetID(),
			Data2 = -1,
			Data3 = -1,
			Option1 = false,
			Option2 = false;
		}
		Events.SerialEventGameMessagePopup(popupInfo);
	end
end

Controls.EditButton:RegisterCallback(Mouse.eLClick, OnEditNameClick);

-------------SP Right click change Unit Name-----------------
Controls.UnitNameButton:RegisterCallback(Mouse.eRClick, OnEditNameClick);
-------------SP Right click change Unit Name END-----------------




------------------------------------------------------
------------------------------------------------------
function TipHandler(control)

	local unit = UI.GetHeadSelectedUnit();
	if not unit then
		return
	end

	local iAction = control:GetVoid1();
	local action = GameInfoActions[iAction];

	local iActivePlayer = Game.GetActivePlayer();
	local pActivePlayer = Players[iActivePlayer];
	local iActiveTeam = Game.GetActiveTeam();
	local pActiveTeam = Teams[iActiveTeam];

	local riverSites, blockedSites, byPlot, stale = ActionSites(unit, iAction)
	if stale then return end
	local riverTargets = riverSites or blockedSites
	local pPlot = riverTargets and Map.GetPlotByIndex(riverTargets[1]) or unit:GetPlot();

	local bBuild = false;

	local bDisabled = false;

	-- Build data
	local iBuildID = action.MissionData;
	local pBuild = GameInfo.Builds[iBuildID];
	local strBuildType = "";
	if (pBuild) then
		strBuildType = pBuild.Type;
	end

	-- Improvement data
	local iImprovement = -1;
	local pImprovement;

	if (pBuild) then
		iImprovement = pBuild.ImprovementType;

		if (iImprovement and iImprovement ~= "NONE") then
			pImprovement = GameInfo.Improvements[iImprovement];
			iImprovement = pImprovement.ID;
		end
	end

	-- Feature data
	local iFeature = pPlot:GetFeatureType();
	local pFeature = GameInfo.Features[iFeature];
	local strFeatureType;
	if (pFeature) then
		strFeatureType = pFeature.Type;
	end

	-- Route data
	local iRoute = -1;
	local pRoute;

	if (pBuild) then
		iRoute = pBuild.RouteType

		if (iRoute and iRoute ~= "NONE") then
			pRoute = GameInfo.Routes[iRoute];
			iRoute = pRoute.ID;
		end
	end

	local strBuildTurnsString = "";
	local strBuildResourceConnectionString = "";
	local strClearFeatureString = "";
	local strBuildYieldString = "";

	local bFirstEntry = true;

	local strToolTip = "";

	local strDisabledString = "";

	local strActionHelp = "";

	-- Not able to perform action
	if not riverSites and not Game.CanHandleAction(iAction) then
		bDisabled = true;
	end

	-- Upgrade has special help text
	if (action.Type == "COMMAND_UPGRADE") then

		-- Add spacing for all entries after the first
		if (bFirstEntry) then
			bFirstEntry = false;
		elseif (not bFirstEntry) then
			strActionHelp = strActionHelp .. "[NEWLINE]";
		end

		strActionHelp = strActionHelp .. "[NEWLINE]";

		local iUnitType = unit:GetUpgradeUnitType();
		local iGoldToUpgrade = unit:UpgradePrice(iUnitType);
		strActionHelp = strActionHelp ..
			Locale.ConvertTextKey("TXT_KEY_UPGRADE_HELP", GameInfo.Units[iUnitType].Description, iGoldToUpgrade);

		strToolTip = strToolTip .. strActionHelp;

		if bDisabled then

			local pActivePlayer = Players[Game.GetActivePlayer()];

			-- Can't upgrade because we're outside our territory
			if (pPlot:GetOwner() ~= unit:GetOwner()) then

				-- Add spacing for all entries after the first
				if (bFirstEntry) then
					bFirstEntry = false;
				elseif (not bFirstEntry) then
					strDisabledString = strDisabledString .. "[NEWLINE][NEWLINE]";
				end

				strDisabledString = strDisabledString .. Locale.ConvertTextKey("TXT_KEY_UPGRADE_HELP_DISABLED_TERRITORY");
			end

			-- Can't upgrade because we're outside of a city
			if (unit:GetDomainType() == DomainTypes.DOMAIN_AIR and not pPlot:IsCity()) then

				-- Add spacing for all entries after the first
				if (bFirstEntry) then
					bFirstEntry = false;
				elseif (not bFirstEntry) then
					strDisabledString = strDisabledString .. "[NEWLINE][NEWLINE]";
				end
				if unit:IsHasPromotion(GameInfo.UnitPromotions["PROMOTION_CARRIER_FIGHTER"].ID) then
					strDisabledString = strDisabledString .. "[COLOR_NEGATIVE_TEXT]" .. Locale.ConvertTextKey("TXT_KEY_SP_SETUP_SCREEN_HELP_12") .. "[ENDCOLOR]";
				else
					strDisabledString = strDisabledString .. Locale.ConvertTextKey("TXT_KEY_UPGRADE_HELP_DISABLED_CITY");
				end
			end

			-- Can't upgrade because we lack the Gold
			if (iGoldToUpgrade > pActivePlayer:GetGold()) then

				-- Add spacing for all entries after the first
				if (bFirstEntry) then
					bFirstEntry = false;
				elseif (not bFirstEntry) then
					strDisabledString = strDisabledString .. "[NEWLINE][NEWLINE]";
				end

				strDisabledString = strDisabledString .. Locale.ConvertTextKey("TXT_KEY_UPGRADE_HELP_DISABLED_GOLD");
			end

			-- Can't upgrade because we lack the Resources
			local strResourcesNeeded = "";

			local iNumResourceNeededToUpgrade;
			local iResourceLoop;

			-- Loop through all resources to see how many we need. If it's > 0 then add to the string
			for pResource in GameInfo.Resources() do
				iResourceLoop = pResource.ID;

				iNumResourceNeededToUpgrade = unit:GetNumResourceNeededToUpgrade(iResourceLoop);

				if (
					iNumResourceNeededToUpgrade > 0 and
						iNumResourceNeededToUpgrade > pActivePlayer:GetNumResourceAvailable(iResourceLoop)) then
					-- Add separator for non-initial entries
					if (strResourcesNeeded ~= "") then
						strResourcesNeeded = strResourcesNeeded .. ", ";
					end

					strResourcesNeeded = strResourcesNeeded ..
						iNumResourceNeededToUpgrade .. " " .. pResource.IconString .. " " .. Locale.ConvertTextKey(pResource.Description);
				end
			end

			-- Build resources required string
			if (strResourcesNeeded ~= "") then

				-- Add spacing for all entries after the first
				if (bFirstEntry) then
					bFirstEntry = false;
				elseif (not bFirstEntry) then
					strDisabledString = strDisabledString .. "[NEWLINE][NEWLINE]";
				end

				strDisabledString = strDisabledString ..
					Locale.ConvertTextKey("TXT_KEY_UPGRADE_HELP_DISABLED_RESOURCES", strResourcesNeeded);
			end

			-- if we can't upgrade due to stacking
			if (pPlot:GetNumFriendlyUnitsOfType(unit) > 2) then
				-- Add spacing for all entries after the first
				if (bFirstEntry) then
					bFirstEntry = false;
				elseif (not bFirstEntry) then
					strDisabledString = strDisabledString .. "[NEWLINE][NEWLINE]";
				end

				strDisabledString = strDisabledString .. Locale.ConvertTextKey("TXT_KEY_UPGRADE_HELP_DISABLED_STACKING");

			end

			if (pActivePlayer:IsLackingTroops()) then
				-- Add spacing for all entries after the first
				if (bFirstEntry) then
					bFirstEntry = false;
				elseif (not bFirstEntry) then
					strDisabledString = strDisabledString .. "[NEWLINE][NEWLINE]";
				end

				strDisabledString = strDisabledString .. Locale.ConvertTextKey("TXT_KEY_NO_ACTION_LACKING_TROOPS");
			end

			strDisabledString = "[COLOR_WARNING_TEXT]" .. strDisabledString .. "[ENDCOLOR]";
		end
	end

	if (action.Type == "MISSION_ALERT" and not unit:IsEverFortifyable()) then
		-- Add spacing for all entries after the first
		if (bFirstEntry) then
			bFirstEntry = false;
		elseif (not bFirstEntry) then
			strActionHelp = strActionHelp .. "[NEWLINE]";
		end

		strActionHelp = "[NEWLINE]" .. Locale.ConvertTextKey("TXT_KEY_MISSION_ALERT_NO_FORTIFY_HELP");
		strToolTip = strToolTip .. strActionHelp;

		-- Golden Age has special help text
	elseif (action.Type == "MISSION_GOLDEN_AGE") then
		-- Add spacing for all entries after the first
		if (bFirstEntry) then
			bFirstEntry = false;
		elseif (not bFirstEntry) then
			strActionHelp = strActionHelp .. "[NEWLINE]";
		end

		local iGALength = unit:GetGoldenAgeTurns();
		strActionHelp = "[NEWLINE]" .. Locale.ConvertTextKey("TXT_KEY_MISSION_START_GOLDENAGE_HELP", iGALength);
		strToolTip = strToolTip .. strActionHelp;

		-- Spread Religion has special help text
	elseif (action.Type == "MISSION_SPREAD_RELIGION") then
		-- Add spacing for all entries after the first
		if (bFirstEntry) then
			bFirstEntry = false;
		elseif (not bFirstEntry) then
			strToolTip = strToolTip .. "[NEWLINE]";
		end
		
		local iNumFollowers = unit:GetNumFollowersAfterSpread();
		local religionName = Game.GetReligionName(unit:GetReligion());

		strToolTip = strToolTip .. Locale.ConvertTextKey("TXT_KEY_MISSION_SPREAD_RELIGION_HELP");
		strToolTip = strToolTip .. "[NEWLINE]----------------[NEWLINE]";
		strToolTip = strToolTip .. Locale.ConvertTextKey("TXT_KEY_MISSION_SPREAD_RELIGION_RESULT", religionName, iNumFollowers);
		strToolTip = strToolTip .. " ";

		local eMajorityReligion = unit:GetMajorityReligionAfterSpread();
		if (eMajorityReligion < ReligionTypes.RELIGION_PANTHEON) then
			strToolTip = strToolTip .. Locale.ConvertTextKey("TXT_KEY_MISSION_MAJORITY_RELIGION_NONE");
		else
			local majorityReligionName = Locale.Lookup(Game.GetReligionName(eMajorityReligion));
			strToolTip = strToolTip .. Locale.ConvertTextKey("TXT_KEY_MISSION_MAJORITY_RELIGION", majorityReligionName);
		end


		-- Paradrop
	elseif (action.Type == "INTERFACEMODE_PARADROP") then
		strToolTip = Locale.Lookup("TXT_KEY_INTERFACEMODE_PARADROP_HELP_WITH_RANGE", unit:GetDropRange());

		-- Help text

	elseif bIsBNW == true then
		-- Sell Exotic Goods

		if (action.Type == "MISSION_SELL_EXOTIC_GOODS") then
			-- Add spacing for all entries after the first
			if (bFirstEntry) then
				bFirstEntry = false;
			elseif (not bFirstEntry) then
				strToolTip = strToolTip .. "[NEWLINE]";
			end

			strToolTip = strToolTip .. "[NEWLINE]" .. Locale.Lookup("TXT_KEY_MISSION_SELL_EXOTIC_GOODS_HELP");

			if (not bDisabled) then
				strToolTip = strToolTip .. "[NEWLINE]----------------[NEWLINE]";
				strToolTip = strToolTip .. "+" .. unit:GetExoticGoodsGoldAmount() .. "[ICON_GOLD]";
				strToolTip = strToolTip .. "[NEWLINE]";
				strToolTip = strToolTip .. Locale.ConvertTextKey("TXT_KEY_EXPERIENCE_POPUP", unit:GetExoticGoodsXPAmount());
			end

			-- Great Scientist
		elseif (action.Type == "MISSION_DISCOVER") then
			-- Add spacing for all entries after the first
			if (bFirstEntry) then
				bFirstEntry = false;
			elseif (not bFirstEntry) then
				strToolTip = strToolTip .. "[NEWLINE]";
			end

			strToolTip = strToolTip .. "[NEWLINE]" .. Locale.Lookup("TXT_KEY_MISSION_DISCOVER_TECH_HELP");

			if (not bDisabled) then
				strToolTip = strToolTip .. "[NEWLINE]----------------[NEWLINE]";
				strToolTip = strToolTip .. "+" .. unit:GetDiscoverAmount() .. "[ICON_RESEARCH]";
			end

			-- Great Engineer
		elseif (action.Type == "MISSION_HURRY") then
			-- Add spacing for all entries after the first
			if (bFirstEntry) then
				bFirstEntry = false;
			elseif (not bFirstEntry) then
				strToolTip = strToolTip .. "[NEWLINE]";
			end

			strToolTip = strToolTip .. "[NEWLINE]" .. Locale.Lookup("TXT_KEY_MISSION_HURRY_PRODUCTION_HELP");

			if (not bDisabled) then
				strToolTip = strToolTip .. "[NEWLINE]----------------[NEWLINE]";
				strToolTip = strToolTip .. "+" .. unit:GetHurryProduction(unit:GetPlot()) .. "[ICON_PRODUCTION]";
			end

			-- Great Merchant
		elseif (action.Type == "MISSION_TRADE") then
			-- Add spacing for all entries after the first
			if (bFirstEntry) then
				bFirstEntry = false;
			elseif (not bFirstEntry) then
				strToolTip = strToolTip .. "[NEWLINE]";
			end

			strToolTip = strToolTip .. "[NEWLINE]" .. Locale.Lookup("TXT_KEY_MISSION_CONDUCT_TRADE_MISSION_HELP");

			if (not bDisabled) then
				strToolTip = strToolTip .. "[NEWLINE]----------------[NEWLINE]";
				strToolTip = strToolTip .. "+" .. unit:GetTradeInfluence(unit:GetPlot()) .. " [ICON_INFLUENCE]";
				strToolTip = strToolTip .. "[NEWLINE]";
				strToolTip = strToolTip .. "+" .. unit:GetTradeGold(unit:GetPlot()) .. "[ICON_GOLD]";
			end

			-- Great Writer
		elseif (action.Type == "MISSION_GIVE_POLICIES") then
			-- Add spacing for all entries after the first
			if (bFirstEntry) then
				bFirstEntry = false;
			elseif (not bFirstEntry) then
				strToolTip = strToolTip .. "[NEWLINE]";
			end

			strToolTip = strToolTip .. "[NEWLINE]" .. Locale.Lookup("TXT_KEY_MISSION_GIVE_POLICIES_HELP");
			local GWBouns = unit:GetGreatPersonOutputModifierFromGWs();
			if GWBouns > 0 then
				strToolTip = strToolTip .. "[NEWLINE]" .. Locale.Lookup("TXT_KEY_GREAT_WRITER_GW_BOUNS", GWBouns);
			end

			if (not bDisabled) then
				strToolTip = strToolTip .. "[NEWLINE]----------------[NEWLINE]";
				strToolTip = strToolTip .. "+" .. unit:GetGivePoliciesCulture() .. "[ICON_CULTURE]";
			end

			-- Great Musician
		elseif (action.Type == "MISSION_ONE_SHOT_TOURISM") then
			-- Add spacing for all entries after the first
			if (bFirstEntry) then
				bFirstEntry = false;
			elseif (not bFirstEntry) then
				strToolTip = strToolTip .. "[NEWLINE]";
			end

			strToolTip = strToolTip .. "[NEWLINE]" .. Locale.Lookup("TXT_KEY_MISSION_ONE_SHOT_TOURISM_HELP");
			local GWBouns = unit:GetGreatPersonOutputModifierFromGWs();
			if GWBouns > 0 then
				strToolTip = strToolTip .. "[NEWLINE]" .. Locale.Lookup("TXT_KEY_GREAT_WRITER_GW_BOUNS", GWBouns);
			end

			if (not bDisabled) then
				strToolTip = strToolTip .. "[NEWLINE]----------------[NEWLINE]";
				strToolTip = strToolTip .. "+" .. unit:GetBlastTourism() .. "[ICON_TOURISM]";
			end

			--Get Plot Corruption Score Report
		elseif (action.Type == "MISSION_FOUND") then
			-- Add spacing for all entries after the first
			if (bFirstEntry) then
				bFirstEntry = false;
			elseif (not bFirstEntry) then
				strActionHelp = strActionHelp .. "[NEWLINE]";
			end

			strActionHelp = "[NEWLINE]" .. Locale.ConvertTextKey(action.Help);
			strToolTip = strToolTip .. strActionHelp;
			if (not bDisabled) then
				local strCorruptionScoreReport = unit:GetPlotCorruptionScoreReport();
				if string.len(strCorruptionScoreReport) > 0 then
					strToolTip = strToolTip .. "[NEWLINE]----------------[NEWLINE][ICON_MANAGEMENT_COST]" .. strCorruptionScoreReport
				end
			end
		
		elseif (action.Help and action.Help ~= "") then

			-- Add spacing for all entries after the first
			if (bFirstEntry) then
				bFirstEntry = false;
			elseif (not bFirstEntry) then
				strActionHelp = strActionHelp .. "[NEWLINE]";
			end

			strActionHelp = "[NEWLINE]" .. Locale.ConvertTextKey(action.Help);
			strToolTip = strToolTip .. strActionHelp;

		end
	elseif (action.Help and action.Help ~= "") then

		-- Add spacing for all entries after the first
		if (bFirstEntry) then
			bFirstEntry = false;
		elseif (not bFirstEntry) then
			strActionHelp = strActionHelp .. "[NEWLINE]";
		end

		strActionHelp = "[NEWLINE]" .. Locale.ConvertTextKey(action.Help);
		strToolTip = strToolTip .. strActionHelp;
	end

	-- Delete has special help text
	if (action.Type == "COMMAND_DELETE") then

		strActionHelp = "";

		-- Add spacing for all entries after the first
		if (bFirstEntry) then
			bFirstEntry = false;
		elseif (not bFirstEntry) then
			strActionHelp = strActionHelp .. "[NEWLINE]";
		end

		strActionHelp = strActionHelp .. "[NEWLINE]";

		local iGoldToScrap = unit:GetScrapGold();

		strActionHelp = strActionHelp .. Locale.ConvertTextKey("TXT_KEY_SCRAP_HELP", iGoldToScrap);

		strToolTip = strToolTip .. strActionHelp;
	end

	-- Build?
	if (action.SubType == ActionSubTypes.ACTIONSUBTYPE_BUILD) then
		bBuild = true;
	end

	-- Not able to perform action
	if (bDisabled) then

		-- Worker build
		if (bBuild) then

			-- Figure out what the name of the thing is that we're looking at
			local strImpRouteKey = "";
			if (pImprovement) then
				strImpRouteKey = pImprovement.Description;
			elseif (pRoute) then
				strImpRouteKey = pRoute.Description;
			end

			if Game.IsPlotExceedMaxBuild(unit:GetOwner(), pPlot:GetPlotIndex()) then
				if (bFirstEntry) then
					bFirstEntry = false;
				elseif (not bFirstEntry) then
					strDisabledString = strDisabledString .. "[NEWLINE]";
				end
				strDisabledString = strDisabledString .. "[NEWLINE]";
				strDisabledString = strDisabledString .. Locale.ConvertTextKey("TXT_KEY_BUILD_BLOCKED_MAX_BUILD_NUM");
			end

			-- Don't have Tech for Build?
			if (pBuild.PrereqTech ~= nil) then
				local pPrereqTech = GameInfo.Technologies[pBuild.PrereqTech];
				local iPrereqTech = pPrereqTech.ID;
				if (iPrereqTech ~= -1 and not pActiveTeam:GetTeamTechs():HasTech(iPrereqTech)) then

					-- Must not be a build which constructs something
					if (pImprovement or pRoute) then

						-- Add spacing for all entries after the first
						if (bFirstEntry) then
							bFirstEntry = false;
						elseif (not bFirstEntry) then
							strDisabledString = strDisabledString .. "[NEWLINE]";
						end

						strDisabledString = strDisabledString .. "[NEWLINE]";
						strDisabledString = strDisabledString ..
							Locale.ConvertTextKey("TXT_KEY_BUILD_BLOCKED_PREREQ_TECH", pPrereqTech.Description, strImpRouteKey);
					end
				end
			end

			-- Trying to build something and are not adjacent to our territory?
			if (pImprovement and pImprovement.InAdjacentFriendly) then
				if (pPlot:GetTeam() ~= unit:GetTeam()) then
					if (not pPlot:IsAdjacentTeam(unit:GetTeam(), true)) then


						-- Add spacing for all entries after the first
						if (bFirstEntry) then
							bFirstEntry = false;
						elseif (not bFirstEntry) then
							strDisabledString = strDisabledString .. "[NEWLINE]";
						end

						strDisabledString = strDisabledString .. "[NEWLINE]";
						strDisabledString = strDisabledString ..
							Locale.ConvertTextKey("TXT_KEY_BUILD_BLOCKED_NOT_IN_ADJACENT_TERRITORY", strImpRouteKey);
					end
				end




				-- Trying to build something outside of our territory?
			elseif (pImprovement and not pImprovement.OutsideBorders) then
				if bIsBNW == true then
					-- Trying to build something in a City-State's territory?
					if (pImprovement and pImprovement.OnlyCityStateTerritory) then
						local bCityStateTerritory = false;
						if (pPlot:IsOwned()) then
							local pPlotOwner = Players[pPlot:GetOwner()];
							if (pPlotOwner and pPlotOwner:IsMinorCiv()) then
								bCityStateTerritory = true;
							end
						end


						if (not bCityStateTerritory) then
							-- Add spacing for all entries after the first
							if (bFirstEntry) then
								bFirstEntry = false;
							elseif (not bFirstEntry) then
								strDisabledString = strDisabledString .. "[NEWLINE]";
							end

							strDisabledString = strDisabledString .. "[NEWLINE]";
							strDisabledString = strDisabledString ..
								Locale.ConvertTextKey("TXT_KEY_BUILD_BLOCKED_NOT_IN_CITY_STATE_TERRITORY", strImpRouteKey);
						end
					end
				end
				if (pPlot:GetTeam() ~= unit:GetTeam()) then


					-- Add spacing for all entries after the first
					if (bFirstEntry) then
						bFirstEntry = false;
					elseif (not bFirstEntry) then
						strDisabledString = strDisabledString .. "[NEWLINE]";
					end

					strDisabledString = strDisabledString .. "[NEWLINE]";
					strDisabledString = strDisabledString ..
						Locale.ConvertTextKey("TXT_KEY_BUILD_BLOCKED_OUTSIDE_TERRITORY", strImpRouteKey);
				end
			end

			-- Trying to build something that requires an adjacent luxury?
			if bIsBNW == true then
				if (pImprovement and pImprovement.AdjacentLuxury) then
					local bAdjacentLuxury = false;

					for loop, direction in ipairs(direction_types) do
						local adjacentPlot = Map.PlotDirection(pPlot:GetX(), pPlot:GetY(), direction);
						if (adjacentPlot ~= nil) then
							local eResourceType = adjacentPlot:GetResourceType();
							if (eResourceType ~= -1) then
								if (Game.GetResourceUsageType(eResourceType) == ResourceUsageTypes.RESOURCEUSAGE_LUXURY) then
									bAdjacentLuxury = true;
								end
							end
						end
					end

					if (not bAdjacentLuxury) then
						-- Add spacing for all entries after the first
						if (bFirstEntry) then
							bFirstEntry = false;
						elseif (not bFirstEntry) then
							strDisabledString = strDisabledString .. "[NEWLINE]";
						end

						strDisabledString = strDisabledString .. "[NEWLINE]";
						strDisabledString = strDisabledString ..
							Locale.ConvertTextKey("TXT_KEY_BUILD_BLOCKED_NO_ADJACENT_LUXURY", strImpRouteKey);
					end
				end

				-- Trying to build something where we can't have two adjacent?
				if (pImprovement and pImprovement.NoTwoAdjacent) then
					local bTwoAdjacent = false;

					for loop, direction in ipairs(direction_types) do
						local adjacentPlot = Map.PlotDirection(pPlot:GetX(), pPlot:GetY(), direction);
						if (adjacentPlot ~= nil) then
							local eImprovementType = adjacentPlot:GetImprovementType();
							if (eImprovementType ~= -1) then
								if (eImprovementType == iImprovement) then
									bTwoAdjacent = true;
								end
							end
							local iBuildProgress = adjacentPlot:GetBuildProgress(iBuildID);
							if (iBuildProgress > 0) then
								bTwoAdjacent = true;
							end
						end
					end

					if (bTwoAdjacent) then
						-- Add spacing for all entries after the first
						if (bFirstEntry) then
							bFirstEntry = false;
						elseif (not bFirstEntry) then
							strDisabledString = strDisabledString .. "[NEWLINE]";
						end

						strDisabledString = strDisabledString .. "[NEWLINE]";
						strDisabledString = strDisabledString ..
							Locale.ConvertTextKey("TXT_KEY_BUILD_BLOCKED_CANNOT_BE_ADJACENT", strImpRouteKey);
					end
				end

			end


			-- Build blocked by a feature here?
			if (pActivePlayer:IsBuildBlockedByFeature(iBuildID, iFeature)) then
				local iFeatureTech;

				local filter = "BuildType = '" .. strBuildType .. "' and FeatureType = '" .. strFeatureType .. "'";
				for row in GameInfo.BuildFeatures(filter) do
					iFeatureTech = GameInfo.Technologies[row.PrereqTech].ID;
				end

				local pFeatureTech = GameInfo.Technologies[iFeatureTech];

				-- Add spacing for all entries after the first
				if (bFirstEntry) then
					bFirstEntry = false;
				elseif (not bFirstEntry) then
					strDisabledString = strDisabledString .. "[NEWLINE]";
				end

				strDisabledString = strDisabledString .. "[NEWLINE]";
				strDisabledString = strDisabledString ..
					Locale.ConvertTextKey("TXT_KEY_BUILD_BLOCKED_BY_FEATURE", pFeatureTech.Description, pFeature.Description);
			end

			-- Not a Worker build, use normal disabled help from XML
		else

			if (action.Type == "MISSION_FOUND" and pActivePlayer:IsEmpireVeryUnhappy()) then
				-- Add spacing for all entries after the first
				if (bFirstEntry) then
					bFirstEntry = false;
				elseif (not bFirstEntry) then
					strDisabledString = strDisabledString .. "[NEWLINE][NEWLINE]";
				end

				strDisabledString = strDisabledString .. Locale.ConvertTextKey("TXT_KEY_MISSION_BUILD_CITY_DISABLED_UNHAPPY");
			
			elseif (action.Type == "MISSION_SPREAD_RELIGION") then
				-- Add spacing for all entries after the first
				if (bFirstEntry) then
					bFirstEntry = false;
				elseif (not bFirstEntry) then
					strDisabledString = strDisabledString .. "[NEWLINE][NEWLINE]";
				end

				local unitX = unit:GetX()
				local unitY = unit:GetY()
				local iCityDefendedAgainstSpreadUntilTurn
				local iRange = 1
				for dx = -iRange, iRange, 1 do
					for dy = -iRange, iRange, 1 do
						local adjacentPlot = Map.PlotXYWithRangeCheck(unitX, unitY, dx, dy, iRange);
						if (adjacentPlot and adjacentPlot:GetPlotCity()) then
							iCityDefendedAgainstSpreadUntilTurn = adjacentPlot:GetPlotCity():GetDefendedAgainstSpreadUntilTurn()
						end
					end
				end
				if iCityDefendedAgainstSpreadUntilTurn then
					strDisabledString = strDisabledString .. Locale.ConvertTextKey("TXT_KEY_MISSION_SPREAD_RELIGION_DISABLED_CITY_NO_SPREAD", iCityDefendedAgainstSpreadUntilTurn);
				end

			elseif (action.Type == "MISSION_CULTURE_BOMB" and pActivePlayer:GetCultureBombTimer() > 0) then
				-- Add spacing for all entries after the first
				if (bFirstEntry) then
					bFirstEntry = false;
				elseif (not bFirstEntry) then
					strDisabledString = strDisabledString .. "[NEWLINE][NEWLINE]";
				end

				strDisabledString = strDisabledString ..
					Locale.ConvertTextKey("TXT_KEY_MISSION_CULTURE_BOMB_DISABLED_COOLDOWN", pActivePlayer:GetCultureBombTimer());

			elseif (action.DisabledHelp and action.DisabledHelp ~= "") then
				-- Add spacing for all entries after the first
				if (bFirstEntry) then
					bFirstEntry = false;
				elseif (not bFirstEntry) then
					strDisabledString = strDisabledString .. "[NEWLINE][NEWLINE]";
				end

				strDisabledString = strDisabledString .. Locale.ConvertTextKey(action.DisabledHelp);
			end
		end

		strDisabledString = "[COLOR_WARNING_TEXT]" .. strDisabledString .. "[ENDCOLOR]";
		strToolTip = strToolTip .. strDisabledString;

	end

	-- Is this a Worker build?
	if (bBuild) then

		local iExtraBuildRate = 0;

		-- Are we building anything right now?
		local iCurrentBuildID = unit:GetBuildType();
		if (iCurrentBuildID == -1 or iBuildID ~= iCurrentBuildID or unit:GetBuildType(1) ~= pPlot:GetPlotIndex()) then
			iExtraBuildRate = unit:WorkRate(true, iBuildID);
		end

		local iBuildTurns = pPlot:GetBuildTurnsLeft(iBuildID, Game.GetActivePlayer(), iExtraBuildRate, iExtraBuildRate);
		--print("iBuildTurns: " .. iBuildTurns);
		if (iBuildTurns > 1) then
			strBuildTurnsString = " ... " .. Locale.ConvertTextKey("TXT_KEY_BUILD_NUM_TURNS", iBuildTurns);
		end

		-- Extra Yield from this build
		local iYieldChange;

		local bFirstYield = true;
		local estimate = not riverTargets and not bDisabled and WaterworkPreview(pPlot, pBuild)
		-- Bank actions list each target below. Never use the first site as an
		-- estimate for all waterworks in the picker.
		local perSite = riverTargets and pImprovement and
			((tonumber(pImprovement.RiverWaterwork) or 0) > 0 or pImprovement.Type == "IMPROVEMENT_SPGR_DAM")
		if riverTargets and pBuild and (pBuild.Repair == true or pBuild.Repair == 1) and pPlot.GetSuppliedWaterworkYields then
			local kind = pPlot:GetImprovementType()
			local old = kind >= 0 and GameInfo.Improvements[kind]
			perSite = old and (old.RiverWaterwork == 1 or old.RiverWaterwork == 2)
		end
		if estimate then
			strBuildYieldString = strBuildYieldString .. estimate
		elseif not perSite then
			for iYield = 0, YieldTypes.NUM_YIELD_TYPES - 1, 1 do
				iYieldChange = pPlot:GetYieldWithBuild(iBuildID, iYield, false, iActivePlayer);
				iYieldChange = iYieldChange - pPlot:CalculateYield(iYield);

				if (iYieldChange ~= 0) then

					-- Add spacing for all entries after the first
					if (bFirstEntry) then
						--strBuildYieldString = strBuildYieldString .. "[NEWLINE]";
						bFirstEntry = false;
					elseif (not bFirstEntry and bFirstYield) then
						strBuildYieldString = strBuildYieldString .. "[NEWLINE]";
					end

					strBuildYieldString = strBuildYieldString .. "[NEWLINE]";

					-- Positive or negative change?
					if (iYieldChange > -1) then
						strBuildYieldString = strBuildYieldString .. "[COLOR_POSITIVE_TEXT]+";
					else
						strBuildYieldString = strBuildYieldString .. "[COLOR_NEGATIVE_TEXT]";
					end

					strBuildYieldString = strBuildYieldString .. iYieldChange .. "[ENDCOLOR]" .. GameInfo.Yields[iYield].IconString .. Locale.ConvertTextKey(GameInfo.Yields[iYield].Description);
					bFirstYield = false;
				end
			end
		end

		--Source from Improvment
		if pImprovement and pImprovement.ImprovementResource ~= nil then
			local item = GameInfo.Resources[pImprovement.ImprovementResource]
			if (pImprovement.ImprovementResourceQuantity <0) then
				strBuildYieldString = strBuildYieldString .."[NEWLINE]".."[COLOR_NEGATIVE_TEXT]"..pImprovement.ImprovementResourceQuantity.."[ENDCOLOR]"..Locale.ConvertTextKey(item.IconString)..Locale.ConvertTextKey(item.Description) ;
			else
				strBuildYieldString = strBuildYieldString .."[NEWLINE]".."[COLOR_POSITIVE_TEXT]".."+"..pImprovement.ImprovementResourceQuantity.."[ENDCOLOR]"..Locale.ConvertTextKey(item.IconString)..Locale.ConvertTextKey(item.Description) ;
			end
		end

		strToolTip = strToolTip .. strBuildYieldString;

		-- Resource connection
		if (pImprovement) then
			local iResourceID = pPlot:GetResourceType(iActiveTeam);
			if (iResourceID ~= -1) then
				if (pPlot:IsResourceConnectedByImprovement(iImprovement)) then
					if (Game.GetResourceUsageType(iResourceID) ~= ResourceUsageTypes.RESOURCEUSAGE_BONUS) then
						local pResource = GameInfo.Resources[pPlot:GetResourceType(iActiveTeam)];
						local strResourceString = pResource.Description;

						-- Add spacing for all entries after the first
						if (bFirstEntry) then
							bFirstEntry = false;
						elseif (not bFirstEntry) then
							strBuildResourceConnectionString = strBuildResourceConnectionString .. "[NEWLINE]";
						end

						strBuildResourceConnectionString = strBuildResourceConnectionString .. "[NEWLINE]";
						strBuildResourceConnectionString = strBuildResourceConnectionString ..
							Locale.ConvertTextKey("TXT_KEY_BUILD_CONNECTS_RESOURCE", pResource.IconString, strResourceString);

						strToolTip = strToolTip .. strBuildResourceConnectionString;
					end
				end
			end
		end

		-- Production for clearing a feature
		if (pFeature) then
			local bFeatureRemoved = pPlot:IsBuildRemovesFeature(iBuildID);
			if (bFeatureRemoved) then

				-- Add spacing for all entries after the first
				if (bFirstEntry) then
					bFirstEntry = false;
				elseif (not bFirstEntry) then
					strClearFeatureString = strClearFeatureString .. "[NEWLINE]";
				end

				strClearFeatureString = strClearFeatureString .. "[NEWLINE]";
				strClearFeatureString = strClearFeatureString ..
					Locale.ConvertTextKey("TXT_KEY_BUILD_FEATURE_CLEARED", pFeature.Description);
			end

			local iFeatureProduction = pPlot:GetFeatureProduction(iBuildID, iActiveTeam);
			if (iFeatureProduction > 0) then
				strClearFeatureString = strClearFeatureString ..
					Locale.ConvertTextKey("TXT_KEY_BUILD_FEATURE_PRODUCTION", iFeatureProduction);

				-- Add period to end if we're not going to append info about feature production
			elseif (bFeatureRemoved) then
				strClearFeatureString = strClearFeatureString .. ".";
			end

			strToolTip = strToolTip .. strClearFeatureString;
		end
	end

	-- Tooltip
	if riverTargets then
		strBuildTurnsString = ""
		if riverSites then
			strToolTip = strToolTip .. "[NEWLINE]" .. Locale.ConvertTextKey("TXT_KEY_SPGR_BANK_PICK")
			for _, index in ipairs(riverSites) do
				strToolTip = strToolTip .. RiverSiteLine(unit, Map.GetPlotByIndex(index), byPlot and GameInfo.Builds[byPlot[index]] or pBuild, false)
			end
		else
			strToolTip = pBuild.Help and Locale.ConvertTextKey(pBuild.Help) or ""
		end
		for _, index in ipairs(blockedSites or {}) do
			strToolTip = strToolTip .. RiverSiteLine(unit, Map.GetPlotByIndex(index), pBuild, true)
		end
	end
	if (strToolTip and strToolTip ~= "") then
		tipControlTable.UnitActionHelp:SetText(strToolTip);
	end

	-- Title
	local text = action.TextKey or action.Type or "Action" .. (buttonIndex - 1);
	if bBuild and pBuild and pBuild.BuildGroup and pBuild.BuildGroup ~= "" then text = pBuild.BuildGroup end
	local strTitleString = "[COLOR_POSITIVE_TEXT]" .. Locale.ConvertTextKey(text) .. "[ENDCOLOR]" .. strBuildTurnsString;
	tipControlTable.UnitActionText:SetText(strTitleString);

	-- HotKey
	if action.SubType == ActionSubTypes.ACTIONSUBTYPE_PROMOTION then
		tipControlTable.UnitActionHotKey:SetText("");
	elseif action.HotKey and action.HotKey ~= "" then
		tipControlTable.UnitActionHotKey:SetText("(" .. tostring(action.HotKey) .. ")");
	else
		tipControlTable.UnitActionHotKey:SetText("");
	end

	-- Autosize tooltip
	tipControlTable.UnitActionMouseover:DoAutoSize();
	local mouseoverSize = tipControlTable.UnitActionMouseover:GetSize();
	if mouseoverSize.x < 350 then
		tipControlTable.UnitActionMouseover:SetSizeVal(350, mouseoverSize.y);
	end

end

function ShowHideHandler(bIshide, bIsInit)
	if (bIshide) then
		local EnemyUnitPanel = ContextPtr:LookUpControl("/InGame/WorldView/EnemyUnitPanel");
		if (EnemyUnitPanel ~= nil) then
			EnemyUnitPanel:SetHide(true);
		end
	end
end

ContextPtr:SetShowHideHandler(ShowHideHandler);

----------------------------------------------------------------
-- 'Active' (local human) player has changed
----------------------------------------------------------------
function OnActivePlayerChanged(iActivePlayer, iPrevActivePlayer)
	g_lastUnitID = -1;
	OnInfoPaneDirty();
end

Events.GameplaySetActivePlayer.Add(OnActivePlayerChanged);

function OnEnemyPanelHide(bIsEnemyPanelHide)
	if (g_bWorkerActionPanelOpen) then
		Controls.WorkerActionPanel:SetHide(not bIsEnemyPanelHide);
	end
end

LuaEvents.EnemyPanelHide.Add(OnEnemyPanelHide);

OnInfoPaneDirty();
