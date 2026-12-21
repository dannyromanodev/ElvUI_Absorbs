------------------------------------------------------------------------
-- ElvUI_Absorbs options: /ec -> Absorbs
--
-- Copyright (C) 2026 ElvUI Absorbs contributors
-- Licensed under the GNU General Public License v2 or later. See LICENSE.
------------------------------------------------------------------------
local E, L, V, P, G = unpack(ElvUI)
local EA = E:GetModule("ElvUI_Absorbs")

local ipairs = ipairs

local UNITS = {
	{"player", "Player"},
	{"target", "Target"},
	{"targettarget", "Target of Target"},
	{"targettargettarget", "Target of Target of Target"},
	{"focus", "Focus"},
	{"focustarget", "Focus Target"},
	{"pet", "Pet"},
	{"pettarget", "Pet Target"},
	{"party", "Party"},
	{"raid", "Raid"},
	{"raid40", "Raid-40"},
	{"raidpet", "Raid Pets"},
	{"tank", "Tank Frames"},
	{"assist", "Assist Frames"},
	{"arena", "Arena"},
	{"boss", "Boss"}
}

local function Disabled()
	return not E.db.absorbs.enable
end

local function GetColor(info)
	local key = info[#info]
	local t, d = E.db.absorbs[key], P.absorbs[key]
	return t.r, t.g, t.b, t.a, d.r, d.g, d.b, d.a
end

local function SetColor(info, r, g, b, a)
	local t = E.db.absorbs[info[#info]]
	t.r, t.g, t.b, t.a = r, g, b, a
	EA:UpdateAll()
end

function EA.InsertOptions()
	local unitArgs = {}
	for i, data in ipairs(UNITS) do
		unitArgs[data[1]] = {
			order = i,
			type = "toggle",
			name = data[2]
		}
	end

	E.Options.args.absorbs = {
		order = 100,
		type = "group",
		name = "Absorbs",
		get = function(info) return E.db.absorbs[info[#info]] end,
		set = function(info, value) E.db.absorbs[info[#info]] = value EA:UpdateAll() end,
		args = {
			header = {
				order = 1,
				type = "header",
				name = "Absorbs"
			},
			intro = {
				order = 2,
				type = "description",
				name = "Shows absorb shields (Power Word: Shield, Divine Aegis, Sacred Shield, Ice Barrier, Anti-Magic Shell...) as a bar on the health of ElvUI unit frames.\n\nThe 3.3.5 client does not report shield sizes, so they are estimated from the combat log. Your own shields are the most accurate. Other players' shields are exact only if they also run an addon with AbsorbsMonitor (this one, or DragonUI); otherwise they are a close estimate.\n"
			},
			enable = {
				order = 3,
				type = "toggle",
				name = "Enable"
			},
			preview = {
				order = 4,
				type = "toggle",
				name = "Preview",
				desc = "Show a test shield of 30% max health on every enabled frame. Turns off on reload.",
				get = function() return EA.preview end,
				set = function(_, value) EA:SetPreview(value) end,
				disabled = Disabled
			},
			style = {
				order = 5,
				type = "select",
				name = "Style",
				desc = "Auto: after the health when the shield fits in the missing health; otherwise it is pinned to the end of the bar and slides back over the health, so the whole shield stays visible.\n\nAfter Health: always after the health and incoming heals, cut off at the end of the bar.\n\nOver Health: drawn over the health, growing back from where the health ends.",
				values = {
					AUTO = "Auto",
					NORMAL = "After Health",
					OVERLAY = "Over Health"
				},
				disabled = Disabled
			},
			appearance = {
				order = 10,
				type = "group",
				guiInline = true,
				name = "Appearance",
				disabled = Disabled,
				args = {
					color = {
						order = 1,
						type = "color",
						name = "Shield Color",
						hasAlpha = true,
						get = GetColor,
						set = SetColor
					},
					matchUnitFrameTexture = {
						order = 2,
						type = "toggle",
						name = "Use UnitFrame Texture",
						desc = "Use the same statusbar texture as your ElvUI unit frames (UnitFrames > General > Bars)."
					},
					texture = {
						order = 3,
						type = "select",
						dialogControl = "LSM30_Statusbar",
						name = "Texture",
						values = _G.AceGUIWidgetLSMlists.statusbar,
						disabled = function() return Disabled() or E.db.absorbs.matchUnitFrameTexture end
					},
					spacer = {
						order = 4,
						type = "description",
						name = " "
					},
					overAbsorb = {
						order = 5,
						type = "toggle",
						name = "Over-Absorb Tick",
						desc = "Show a thin line at the end of the health bar when the shield is bigger than the missing health."
					},
					overAbsorbColor = {
						order = 6,
						type = "color",
						name = "Tick Color",
						hasAlpha = true,
						get = GetColor,
						set = SetColor,
						disabled = function() return Disabled() or not E.db.absorbs.overAbsorb end
					}
				}
			},
			units = {
				order = 20,
				type = "group",
				guiInline = true,
				name = "Unit Frames",
				disabled = Disabled,
				get = function(info) return E.db.absorbs.units[info[#info]] end,
				set = function(info, value) E.db.absorbs.units[info[#info]] = value EA:UpdateAll() end,
				args = unitArgs
			},
			text = {
				order = 30,
				type = "group",
				guiInline = true,
				name = "Text",
				args = {
					tagInfo = {
						order = 1,
						type = "description",
						name = "Add |cff1784d1[absorbs]|r to any unit frame text to show the shield amount, for example Health > Text Format: |cff1784d1[health:current] [absorbs]|r"
					}
				}
			}
		}
	}
end
