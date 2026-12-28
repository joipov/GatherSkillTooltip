local _, ns = ...

local Settings = Settings
local CreateSettingsListSectionHeaderInitializer = CreateSettingsListSectionHeaderInitializer
local CreateSettingsButtonInitializer = CreateSettingsButtonInitializer

local optionSettings = {}

function ns.OpenSettings()
	if not ns.settingsCategory then
		ns.InitOptions()
	end
	if not ns.settingsCategory then
		ns.Print(ns.L.OPEN_FAILED)
		return
	end
	Settings.OpenToCategory(ns.settingsCategory:GetID())
end

function _G.GatherSkillTooltip_OnAddonCompartmentClick()
	ns.OpenSettings()
end

function _G.GatherSkillTooltip_OnAddonCompartmentEnter(_, owner)
	if not GameTooltip then
		return
	end
	GameTooltip:SetOwner(owner or UIParent, "ANCHOR_LEFT")
	GameTooltip:AddLine(ns.DISPLAY)
	GameTooltip:AddLine(ns.L.CLICK_SETTINGS, 1, 1, 1)
	GameTooltip:Show()
end

function _G.GatherSkillTooltip_OnAddonCompartmentLeave()
	if GameTooltip then
		GameTooltip:Hide()
	end
end

-- Number boxes by settings row. Blizzard shares its row frames between addons,
-- so the box is not stored on the frame.
local pixelBoxes = {}

function ns.InitOptions()
	if ns.settingsCategory then
		return
	end

	local L = ns.L
	local example = ns.ExampleHerb()
	local herbName = ns.ProfessionName(ns.HERB_SKILL_LINE, L.HERBALISM)
	local mineName = ns.ProfessionName(ns.MINE_SKILL_LINE, L.MINING)
	local skinName = ns.ProfessionName(ns.SKIN_SKILL_LINE, L.SKINNING)
	local findHerbs = ns.SpellName(ns.FIND_HERBS_SPELL, L.FIND_HERBS)
	local findMinerals = ns.SpellName(ns.FIND_MINERALS_SPELL, L.FIND_MINERALS)

	local category, layout = Settings.RegisterVerticalLayoutCategory(ns.DISPLAY)
	ns.settingsCategory = category

	local function AddCheckbox(key, label, tooltip, default)
		if default == nil then
			default = ns.defaults and ns.defaults[key]
		end
		if default == nil then
			default = true
		end
		local setting = Settings.RegisterAddOnSetting(
			category,
			"GATHERSKILLTOOLTIP_" .. key:upper(),
			key,
			ns.db,
			Settings.VarType.Boolean,
			label,
			default
		)
		local function OnChanged()
			ns.QueueTrackingCheck()
			ns.UpdateLootEvents()
			if key == "showMinimapButton" then
				ns.UpdateMinimapButton()
			end
			if not ns.db.enabled or not ns.db.warnTrain then
				ns.HideTrainWarning()
			end
			if key == "enabled" or key == "bannerUnlocked" then
				ns.ApplyBannerLayout()
			end
		end
		setting:SetValueChangedCallback(OnChanged)
		optionSettings[key] = setting
		return Settings.CreateCheckbox(category, setting, tooltip), setting
	end

	local function AddHeader(text)
		layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(text))
	end

	local _, enabledSetting = AddCheckbox(
		"enabled",
		L.ENABLE:format(ns.DISPLAY),
		L.ENABLE_TIP
	)

	local function GateOn(initializer)
		if not initializer then
			return
		end
		if initializer.AddModifyPredicate then
			initializer:AddModifyPredicate(function()
				return enabledSetting:GetValue()
			end)
		end
		if initializer.AddEvaluateStateCVar then
			initializer:AddEvaluateStateCVar("GATHERSKILLTOOLTIP_ENABLED")
		end
	end

	local function Nest(child, parentInit, parentSetting)
		if not child then
			return
		end
		if child.SetParentInitializer then
			child:SetParentInitializer(parentInit, function()
				return enabledSetting:GetValue() and parentSetting:GetValue()
			end)
			return
		end
		GateOn(child)
	end

	AddHeader(L.HEADER_PROFESSIONS)
	local herbCheckbox = AddCheckbox("herbalism", herbName, L.HERBALISM_TIP)
	local mineCheckbox = AddCheckbox("mining", mineName, L.MINING_TIP)
	local skinCheckbox = AddCheckbox("skinning", skinName, L.SKINNING_TIP)

	AddHeader(L.HEADER_TOOLTIP)
	local currentCheckbox = AddCheckbox("showCurrent", L.SHOW_CURRENT, L.SHOW_CURRENT_TIP:format(example))
	local requiredCheckbox = AddCheckbox("showRequired", L.SHOW_REQUIRED, L.SHOW_REQUIRED_TIP:format(example))
	local colorCheckbox = AddCheckbox("color", L.COLOR, L.COLOR_TIP)
	local learnCheckbox = AddCheckbox("learnChat", L.LEARN_CHAT, L.LEARN_CHAT_TIP, false)

	AddHeader(L.HEADER_TRACKING)
	local warnCheckbox, warnSetting = AddCheckbox(
		"warnTracking",
		L.WARN_TRACKING,
		L.WARN_TRACKING_TIP:format(findHerbs, findMinerals)
	)
	local bannerFontSlider
	if Settings.CreateSliderOptions and Settings.CreateSlider then
		local fontSetting = Settings.RegisterAddOnSetting(
			category,
			"GATHERSKILLTOOLTIP_BANNERFONT",
			"bannerFont",
			ns.db,
			Settings.VarType.Number,
			L.BANNER_SIZE,
			ns.defaults.bannerFont
		)
		fontSetting:SetValueChangedCallback(function()
			ns.db.bannerFont = ns.ClampBannerFont(ns.db.bannerFont)
			ns.ApplyBannerLayout()
		end)
		optionSettings.bannerFont = fontSetting
		local fontOpts = Settings.CreateSliderOptions(10, 32, 1)
		if MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label then
			fontOpts:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
				return tostring(math.floor(value + 0.5))
			end)
		end
		bannerFontSlider = Settings.CreateSlider(category, fontSetting, fontOpts, L.BANNER_SIZE_TIP)
	end
	local bannerUnlockCheckbox, bannerUnlockSetting = AddCheckbox(
		"bannerUnlocked",
		L.BANNER_UNLOCK,
		L.BANNER_UNLOCK_TIP,
		false
	)
	ns.bannerUnlockSetting = bannerUnlockSetting
	local function AddPixelSetting(key, label, tooltip, lo, hi)
		local setting = Settings.RegisterAddOnSetting(
			category,
			"GATHERSKILLTOOLTIP_" .. key:upper(),
			key,
			ns.db,
			Settings.VarType.Number,
			label,
			ns.defaults[key]
		)
		setting:SetValueChangedCallback(function()
			ns.db.bannerX, ns.db.bannerY = ns.ClampBannerOffset(ns.db.bannerX, ns.db.bannerY)
			if ns.ApplyBannerPosition then
				ns.ApplyBannerPosition()
			end
		end)
		optionSettings[key] = setting
		local control
		local initializer
		if Settings.CreateElementInitializer then
			initializer = Settings.CreateElementInitializer("SettingsListElementTemplate", {
				name = label,
				tooltipText = tooltip,
			})
		end
		if initializer and initializer.InitFrame then
			local origInit = initializer.InitFrame
			function initializer:InitFrame(frame)
				if not frame.cbrHandles and Settings.CreateCallbackHandleContainer then
					frame.cbrHandles = Settings.CreateCallbackHandleContainer()
				end
				origInit(self, frame)
				local box = pixelBoxes[frame]
				if not box then
					box = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
					box:SetAutoFocus(false)
					box:SetSize(70, 20)
					box:SetMaxLetters(7)
					box:SetPoint("RIGHT", frame, "RIGHT", -16, 0)
					box:SetFontObject(GameFontHighlightSmall)
					box:SetJustifyH("CENTER")
					pixelBoxes[frame] = box
				end
				-- The settings list reuses row frames, so bind this row every time.
				local function Commit()
					local n = tonumber(box:GetText())
					if type(n) == "number" and n == n then
						setting:SetValue(n)
					else
						box:SetText(tostring(ns.db[key]))
					end
				end
				box:SetScript("OnEnterPressed", function()
					Commit()
					box:ClearFocus()
				end)
				box:SetScript("OnEscapePressed", function()
					box.reverting = true
					box:SetText(tostring(ns.db[key]))
					box:ClearFocus()
					box.reverting = false
				end)
				box:SetScript("OnEditFocusLost", function()
					if box.reverting then
						return
					end
					Commit()
				end)
				box:Show()
				if not box:HasFocus() then
					box:SetText(tostring(ns.db[key]))
				end
			end
			function initializer:Resetter(frame)
				if frame.cbrHandles then
					frame.cbrHandles:Unregister()
				end
				if pixelBoxes[frame] then
					pixelBoxes[frame]:Hide()
				end
			end
			layout:AddInitializer(initializer)
			control = initializer
		elseif Settings.CreateSliderOptions and Settings.CreateSlider then
			local options = Settings.CreateSliderOptions(lo, hi, 1)
			if MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label then
				options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
					return string.format("%.0f", value)
				end)
			end
			control = Settings.CreateSlider(category, setting, options, tooltip)
		end
		return control, setting
	end
	local bannerXControl, bannerXSetting = AddPixelSetting("bannerX", L.BANNER_X, L.BANNER_X_TIP, -4000, 4000)
	local bannerYControl, bannerYSetting = AddPixelSetting("bannerY", L.BANNER_Y, L.BANNER_Y_TIP, -4000, 4000)
	ns.bannerXSetting = bannerXSetting
	ns.bannerYSetting = bannerYSetting

	AddHeader(L.HEADER_TRAINER)
	local trainCheckbox = AddCheckbox(
		"warnTrain",
		L.WARN_TRAIN,
		L.WARN_TRAIN_TIP:format(herbName, mineName, skinName)
	)

	if CreateSettingsButtonInitializer then
		layout:AddInitializer(CreateSettingsButtonInitializer(
			L.RESET_SETTINGS,
			L.RESET,
			ns.ResetAllSettings,
			L.RESET_TIP,
			true
		))
	end

	GateOn(herbCheckbox)
	GateOn(mineCheckbox)
	GateOn(skinCheckbox)
	GateOn(currentCheckbox)
	GateOn(requiredCheckbox)
	GateOn(colorCheckbox)
	GateOn(learnCheckbox)
	GateOn(warnCheckbox)
	GateOn(trainCheckbox)
	Nest(bannerFontSlider, warnCheckbox, warnSetting)
	Nest(bannerUnlockCheckbox, warnCheckbox, warnSetting)
	Nest(bannerXControl, warnCheckbox, warnSetting)
	Nest(bannerYControl, warnCheckbox, warnSetting)

	AddCheckbox(
		"showMinimapButton",
		L.SHOW_MINIMAP,
		L.SHOW_MINIMAP_TIP
	)

	ns.AddProfileShareButtons(category)

	Settings.RegisterAddOnCategory(category)
end

function ns.ResetAllSettings()
	local db = ns.db
	local defaults = ns.defaults
	if not db or not defaults then
		return
	end
	for key, setting in pairs(optionSettings) do
		local value = defaults[key]
		if key == "bannerUnlocked" then
			value = false
		end
		if value ~= nil and setting:GetValue() ~= value then
			setting:SetValue(value)
		end
	end
	ns.ResetSettings(db)
	ns.UpdateMinimapButton()
	ns.ApplyBannerLayout()
	ns.QueueTrackingCheck()
	ns.UpdateLootEvents()
	if not db.warnTrain then
		ns.HideTrainWarning()
	end
	ns.Print(ns.L.RESET_DONE)
end

_G.SLASH_GATHERSKILLTOOLTIP1 = "/gst"
_G.SLASH_GATHERSKILLTOOLTIP2 = "/gatherskilltooltip"
_G.SlashCmdList.GATHERSKILLTOOLTIP = function(msg)
	local raw = msg and msg:match("^%s*(.-)%s*$") or ""
	local lower = raw:lower()
	if lower == "reset" then
		ns.ResetAllSettings()
		return
	end
	if lower == "debug" then
		if ns.db then
			ns.db.debug = not ns.db.debug
			ns.Print("debug " .. (ns.db.debug and ns.L.DEBUG_ON or ns.L.DEBUG_OFF))
		end
		return
	end
	if lower == "help" then
		ns.Print("Type /gst to open settings. /gst reset resets settings. /gst forget <name> removes a learned node. /gst debug toggles debug output. /gst stats prints tooltip counters.")
		return
	end
	if lower:match("^forget%s+") then
		local name = raw:sub(7):match("^%s*(.-)%s*$")
		local removed = ns.ForgetCustomNode(name)
		if removed then
			ns.Print(string.format('Forgot learned node "%s".', removed))
		else
			ns.Print("No learned node by that name.")
		end
		return
	end
	if lower == "stats" then
		-- Diagnostic counters. English only, not user-facing.
		local s = ns.fallbackStats
		if s then
			ns.Print(string.format(
				"tooltip fallback: shown %d, checked %d, applied %d, skipped %d, retried %d",
				s.shown, s.checked, s.applied, s.skipped, s.retried
			))
		end
		return
	end
	ns.OpenSettings()
end
