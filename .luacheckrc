-- luacheck configuration, modeled on the BigWigs layout:
-- Lua 5.1 semantics, an explicit list of WoW globals this addon reads, and
-- only the intentional globals it writes. Anything else is an error.
std = "lua51"
max_line_length = false
self = false

exclude_files = {
	".release/",
	".annotations/",
	"assets/",
}

-- Unit tests run under plain Lua 5.1 / LuaJIT and stub the few WoW globals
-- the loaded files bind at load time.
files["tests/"] = {
	std = "lua51",
	globals = {
		"issecretvalue",
		"canaccessvalue",
		"issecrettable",
		"canaccesstable",
		"C_Item",
		"C_Spell",
		"C_Timer",
		"C_TradeSkillUI",
		"GetLootSlotLink",
		"GetLootSourceInfo",
		"GetNumLootItems",
		"GetProfessionInfo",
		"GetProfessions",
		"GetTime",
		"UnitExists",
		"UnitNameFromGUID",
	},
}

-- Globals written on purpose.
globals = {
	"GatherSkillTooltipDB",
	"GatherSkillTooltip_OnAddonCompartmentClick",
	"GatherSkillTooltip_OnAddonCompartmentEnter",
	"GatherSkillTooltip_OnAddonCompartmentLeave",
	"SLASH_GATHERSKILLTOOLTIP1",
	"SLASH_GATHERSKILLTOOLTIP2",
	"StaticPopupDialogs",
	SlashCmdList = { fields = { "GATHERSKILLTOOLTIP" } },
}

-- WoW API and Blizzard UI globals read by this addon (build 70862).
read_globals = {
	-- Lua extensions and secret-value helpers
	"issecretvalue",
	"canaccessvalue",
	"issecrettable",
	"canaccesstable",

	-- Namespaces
	"C_AddOns",
	"C_Item",
	"C_Minimap",
	"C_Spell",
	"C_Timer",
	"C_TradeSkillUI",
	"Enum",

	-- Functions
	"CastSpellByID",
	"CreateFrame",
	"GetCursorPosition",
	"GetLootSlotLink",
	"GetLootSourceInfo",
	"GetMouseFoci",
	"GetNumLootItems",
	"GetProfessionInfo",
	"GetProfessions",
	"GetTime",
	"InCombatLockdown",
	"UnitCanAttack",
	"UnitCreatureType",
	"UnitExists",
	"UnitGUID",
	"UnitIsDead",
	"UnitIsPlayer",
	"UnitIsTapDenied",
	"UnitLevel",
	"UnitName",
	"UnitNameFromGUID",
	"UnitPlayerControlled",
	"UnitTokenFromGUID",

	-- Frames and UI objects
	"GameTooltip",
	"Minimap",
	"UIParent",
	"WorldFrame",
	"Settings",
	"CreateSettingsListSectionHeaderInitializer",
	"CreateSettingsButtonInitializer",
	"MinimalSliderWithSteppersMixin",
	"GameFontHighlightSmall",
	"TooltipDataProcessor",

	-- Global strings
	"UNIT_SKINNABLE_LEATHER",

	"SettingsPanel",
	"OKAY",
	"CANCEL",
	"ChatFontNormal",
	"ReloadUI",
	"StaticPopup_Show",
}
