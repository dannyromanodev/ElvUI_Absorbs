------------------------------------------------------------------------
-- ElvUI_Absorbs
--
-- Shows absorb shields (Power Word: Shield, Divine Aegis, Sacred Shield,
-- Ice Barrier, Mana Shield, Anti-Magic Shell, ...) as a bar on ElvUI
-- unit frames.
--
-- The 3.3.5a client has no absorb API, so the shield amounts are
-- estimated from the combat log by the bundled AbsorbsMonitor-1.0
-- library (GPL-2, see Libs\AbsorbsMonitor-1.0). DragonUI uses the same
-- library for its shield bar.
--
-- Copyright (C) 2026 ElvUI Absorbs contributors
--
-- This program is free software; you can redistribute it and/or modify
-- it under the terms of the GNU General Public License as published by
-- the Free Software Foundation; either version 2 of the License, or
-- (at your option) any later version. See LICENSE.
------------------------------------------------------------------------
local addonName = ...
local E, L, V, P, G = unpack(ElvUI)
local UF = E:GetModule("UnitFrames")
local ElvUF = E.oUF
local LSM = E.Libs.LSM or LibStub("LibSharedMedia-3.0")
local AM = LibStub("AbsorbsMonitor-1.0", true)

local EA = E:NewModule("ElvUI_Absorbs")
EA.AbsorbsMonitor = AM

--Lua functions
local min = math.min
local pairs, ipairs = pairs, ipairs
local wipe = wipe
--WoW API / Variables
local CreateFrame = CreateFrame
local UnitGUID = UnitGUID
local UnitHealth = UnitHealth
local UnitHealthMax = UnitHealthMax
local UnitIsDeadOrGhost = UnitIsDeadOrGhost
local hooksecurefunc = hooksecurefunc

local ELEMENT = "ElvUI_Absorbs"
local PREVIEW_FRACTION = 0.3 -- size of the fake shield shown by the Preview option

------------------------------------------------------------------------
-- Profile defaults (ElvUI's AceDB picks these up at PLAYER_LOGIN)
------------------------------------------------------------------------
P.absorbs = {
	enable = true,
	style = "AUTO", -- AUTO, NORMAL, OVERLAY
	color = {r = 1, g = 1, b = 1, a = 0.5},
	matchUnitFrameTexture = true, -- use the UnitFrames statusbar texture
	texture = "ElvUI Blank",
	overAbsorb = true, -- tick at the end of the bar when the shield is bigger than the missing health
	overAbsorbColor = {r = 1, g = 1, b = 1, a = 0.9},
	units = {
		player = true,
		target = true,
		targettarget = true,
		targettargettarget = false,
		focus = true,
		focustarget = false,
		pet = true,
		pettarget = false,
		party = true,
		raid = true,
		raid40 = true,
		raidpet = false,
		tank = true,
		assist = true,
		arena = true,
		boss = true
	}
}

------------------------------------------------------------------------
-- Drawing
------------------------------------------------------------------------
local tracked = {} -- unit frames that currently have the element enabled
EA.tracked = tracked
EA.preview = false

local function HideBars(element)
	element.bar:Hide()
	element.tick:Hide()
end

local function BarValue(bar)
	if bar and bar:IsShown() then
		return bar:GetValue() or 0
	end

	return 0
end

function EA:UpdateFrame(frame)
	local element = frame.ElvUI_AbsorbBar
	if not element or not tracked[frame] then return end

	local unit = frame.unit
	if not unit or UnitIsDeadOrGhost(unit) then
		return HideBars(element)
	end

	local maxHealth = UnitHealthMax(unit)
	if not maxHealth or maxHealth <= 0 then
		return HideBars(element)
	end

	local guid = UnitGUID(unit)
	local total = (guid and AM.Unit_Total(guid)) or 0
	if self.preview and total < maxHealth * PREVIEW_FRACTION then
		total = maxHealth * PREVIEW_FRACTION
	end

	if total <= 0 then
		return HideBars(element)
	end

	local healthBar = frame.Health
	local vertical = healthBar:GetOrientation() == "VERTICAL"
	local size
	if vertical then
		size = healthBar:GetHeight()
	else
		size = healthBar:GetWidth()
	end

	if not size or size <= 0 then
		return HideBars(element)
	end

	local health = UnitHealth(unit)
	local healthTexture = healthBar:GetStatusBarTexture()

	-- Find where ElvUI's heal prediction bars end, so the shield goes after them.
	local anchor, heals = healthTexture, 0
	local healComm = frame.HealCommBar
	if healComm and frame:IsElementEnabled("HealComm4") then
		local value = BarValue(healComm.myBar)
		if value > 0 then
			heals = heals + value
			anchor = healComm.myBar:GetStatusBarTexture()
		end

		value = BarValue(healComm.otherBar)
		if value > 0 then
			heals = heals + value
			anchor = healComm.otherBar:GetStatusBarTexture()
		end
	end

	local missing = maxHealth - health - heals
	if missing < 0 then missing = 0 end

	local db = E.db.absorbs
	local style = db.style
	local bar = element.bar
	local amount

	bar:ClearAllPoints()
	if style == "OVERLAY" then
		-- Over the health, growing back from where the health ends.
		amount = min(total, health)
		if vertical then
			bar:SetPoint("TOPLEFT", healthTexture, "TOPLEFT")
			bar:SetPoint("TOPRIGHT", healthTexture, "TOPRIGHT")
		else
			bar:SetPoint("TOPRIGHT", healthTexture, "TOPRIGHT")
			bar:SetPoint("BOTTOMRIGHT", healthTexture, "BOTTOMRIGHT")
		end
	elseif style == "NORMAL" or total <= missing then
		-- After the health (and incoming heals), cut off at the end of the bar.
		amount = min(total, missing)
		if vertical then
			bar:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT")
			bar:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT")
		else
			bar:SetPoint("TOPLEFT", anchor, "TOPRIGHT")
			bar:SetPoint("BOTTOMLEFT", anchor, "BOTTOMRIGHT")
		end
	else
		-- AUTO and the shield does not fit: pin it to the end of the bar
		-- so the whole shield stays visible, sliding over the health.
		amount = min(total, maxHealth)
		if vertical then
			bar:SetPoint("TOPLEFT", healthBar, "TOPLEFT")
			bar:SetPoint("TOPRIGHT", healthBar, "TOPRIGHT")
		else
			bar:SetPoint("TOPRIGHT", healthBar, "TOPRIGHT")
			bar:SetPoint("BOTTOMRIGHT", healthBar, "BOTTOMRIGHT")
		end
	end

	local length = amount / maxHealth * size
	if length < 1 then
		bar:Hide()
	else
		if vertical then
			bar:SetHeight(length)
		else
			bar:SetWidth(length)
		end
		bar:Show()
	end

	-- Over-absorb tick: the shield is bigger than the missing health.
	local tick = element.tick
	if db.overAbsorb and total > missing then
		local thickness = E:Scale(2)
		tick:ClearAllPoints()
		if vertical then
			tick:SetPoint("TOPLEFT", healthBar, "TOPLEFT")
			tick:SetPoint("TOPRIGHT", healthBar, "TOPRIGHT")
			tick:SetHeight(thickness)
		else
			tick:SetPoint("TOPRIGHT", healthBar, "TOPRIGHT")
			tick:SetPoint("BOTTOMRIGHT", healthBar, "BOTTOMRIGHT")
			tick:SetWidth(thickness)
		end
		tick:Show()
	else
		tick:Hide()
	end
end

------------------------------------------------------------------------
-- oUF element
------------------------------------------------------------------------
local function Update(frame, _, unit)
	if unit and unit ~= frame.unit then return end
	EA:UpdateFrame(frame)
end

local function Enable(frame)
	local element = frame.ElvUI_AbsorbBar
	if not element then return end

	frame:RegisterEvent("UNIT_HEALTH", Update)
	frame:RegisterEvent("UNIT_MAXHEALTH", Update)

	tracked[frame] = true
	element.holder:Show()

	return true
end

local function Disable(frame)
	local element = frame.ElvUI_AbsorbBar
	if not element then return end

	frame:UnregisterEvent("UNIT_HEALTH", Update)
	frame:UnregisterEvent("UNIT_MAXHEALTH", Update)

	tracked[frame] = nil
	HideBars(element)
	element.holder:Hide()
end

ElvUF:AddElement(ELEMENT, Update, Enable, Disable)

------------------------------------------------------------------------
-- Building and configuring the bar on a unit frame
------------------------------------------------------------------------
local function Construct(frame)
	local health = frame.Health

	local holder = CreateFrame("Frame", nil, health)
	holder:SetAllPoints(health)
	holder:EnableMouse(false)

	local bar = holder:CreateTexture(nil, "ARTWORK")
	bar:Hide()

	local tick = holder:CreateTexture(nil, "OVERLAY")
	tick:SetTexture(E.media.blankTex)
	tick:Hide()

	local element = {holder = holder, bar = bar, tick = tick}
	frame.ElvUI_AbsorbBar = element

	return element
end

local function GetBarTexture()
	local db = E.db.absorbs
	local name = db.texture
	if db.matchUnitFrameTexture and E.db.unitframe then
		name = E.db.unitframe.statusbar
	end

	return LSM:Fetch("statusbar", name) or E.media.blankTex
end

-- Redraw the shield whenever ElvUI's heal prediction moves, since the
-- shield is drawn after the incoming-heal bars.
local function HookHealComm(frame)
	local healComm = frame.HealCommBar
	if not healComm or healComm.ElvUI_AbsorbsHooked then return end
	healComm.ElvUI_AbsorbsHooked = true

	local postUpdate = healComm.PostUpdate
	healComm.PostUpdate = function(element, ...)
		if postUpdate then
			postUpdate(element, ...)
		end

		if tracked[frame] then
			EA:UpdateFrame(frame)
		end
	end
end

function EA:ConfigureFrame(frame)
	local health = frame and frame.Health
	if not health or not frame.__elements then return end

	local db = E.db.absorbs
	local unitType = frame.unitframeType
	local enabled = AM and db and db.enable and unitType and db.units[unitType]

	local element = frame.ElvUI_AbsorbBar
	if not enabled then
		if element and frame:IsElementEnabled(ELEMENT) then
			frame:DisableElement(ELEMENT)
		end
		return
	end

	if not element then
		element = Construct(frame)
	end

	element.holder:SetFrameLevel(health:GetFrameLevel() + 2) -- above the health and heal prediction bars

	local c = db.color
	element.bar:SetTexture(GetBarTexture())
	element.bar:SetVertexColor(c.r, c.g, c.b, c.a)

	local t = db.overAbsorbColor
	element.tick:SetVertexColor(t.r, t.g, t.b, t.a)

	HookHealComm(frame)

	if not frame:IsElementEnabled(ELEMENT) then
		frame:EnableElement(ELEMENT)
	end

	self:UpdateFrame(frame)
end

function EA:UpdateAll()
	for _, frame in ipairs(ElvUF.objects) do
		self:ConfigureFrame(frame)
	end
end

function EA:UpdateTextures()
	local texture = GetBarTexture()
	for frame in pairs(tracked) do
		frame.ElvUI_AbsorbBar.bar:SetTexture(texture)
	end
end

function EA:SetPreview(enable)
	self.preview = enable and true or false
	for frame in pairs(tracked) do
		self:UpdateFrame(frame)
	end
end

-- ElvUI calls Configure_HealthBar for every unit frame it builds or
-- updates (profile change, option change, group frame update, ...).
hooksecurefunc(UF, "Configure_HealthBar", function(_, frame)
	EA:ConfigureFrame(frame)
end)

------------------------------------------------------------------------
-- AbsorbsMonitor callbacks
-- Changes are collected and drawn once per rendered frame, so a burst of
-- combat-log hits on shielded raid members costs one pass.
------------------------------------------------------------------------
local dirtyGUIDs, dirtyAll = {}, false

local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(self)
	self:Hide()

	local all = dirtyAll
	dirtyAll = false

	for frame in pairs(tracked) do
		local unit = frame.unit
		if unit and frame:IsVisible() and (all or dirtyGUIDs[UnitGUID(unit) or ""]) then
			EA:UpdateFrame(frame)
		end
	end

	wipe(dirtyGUIDs)
end)

local function MarkGUID(guid)
	if guid then
		dirtyGUIDs[guid] = true
		driver:Show()
	end
end

-- CallbackHandler calls these as func(event, ...)
local function OnUnitChanged(_, guid)
	MarkGUID(guid)
end

local function OnEffectApplied(_, _, _, destGUID)
	MarkGUID(destGUID)
end

local function OnAreaChanged()
	dirtyAll = true
	driver:Show()
end

------------------------------------------------------------------------
-- [absorbs] text tag
------------------------------------------------------------------------
ElvUF.Tags.Methods["absorbs"] = function(unit)
	if not AM then return end

	local guid = UnitGUID(unit)
	local total = (guid and AM.Unit_Total(guid)) or 0
	if total > 0 then
		return E:ShortValue(total)
	end
end
ElvUF.Tags.OnUpdateThrottle["absorbs"] = 0.25
E:AddTagInfo("absorbs", "Health", "Displays the estimated absorb shield on the unit (ElvUI Absorbs)")

------------------------------------------------------------------------
-- Module
------------------------------------------------------------------------
function EA:Initialize()
	if self.Initialized then return end
	self.Initialized = true

	if not AM then
		E:Print("|cff1784d1ElvUI Absorbs|r: AbsorbsMonitor-1.0 failed to load, absorb bars are disabled.")
		return
	end

	AM.RegisterCallback(self, "UnitUpdated", OnUnitChanged)
	AM.RegisterCallback(self, "UnitCleared", OnUnitChanged)
	AM.RegisterCallback(self, "EffectApplied", OnEffectApplied)
	AM.RegisterCallback(self, "EffectUpdated", OnUnitChanged)
	AM.RegisterCallback(self, "EffectRemoved", OnUnitChanged)
	AM.RegisterCallback(self, "AreaCreated", OnAreaChanged)
	AM.RegisterCallback(self, "AreaUpdated", OnAreaChanged)
	AM.RegisterCallback(self, "AreaCleared", OnAreaChanged)

	hooksecurefunc(UF, "Update_StatusBars", function()
		EA:UpdateTextures()
	end)

	-- ElvUI builds every plugin's options in one loop with no error
	-- protection, so an error here must not stop the other plugins' menus.
	LibStub("LibElvUIPlugin-1.0"):RegisterPlugin(addonName, function()
		local ok, err = pcall(EA.InsertOptions)
		if not ok then
			geterrorhandler()(err)
		end
	end)

	-- Pick up any frame ElvUI configured before this module initialized.
	self:UpdateAll()
end

E:RegisterModule(EA:GetName())
