if not Cursive.superwow then
	return
end

local ui = Cursive.ui
local utils = Cursive.utils

local function UpdateTargetDebuffPanelFrame()
	if not ui.targetDebuffPanel then
		return
	end

	local config = Cursive.db.profile
	local frame = ui.targetDebuffPanel

	frame:EnableMouse(not config.clickthrough)
	frame:ClearAllPoints()
	frame:SetPoint(config.targetpanelanchor, UIParent, config.targetpanelanchor, config.targetpanelx, config.targetpanely)
	frame:SetScale(config.targetpanelscale)

	if config.targetpanelshowbackdrop then
		frame:SetBackdrop(ui.background)
		frame:SetBackdropColor(0, 0, 0, 0.6)
	else
		frame:SetBackdrop(nil)
	end

	local iconSize = config.targetpaneliconsize
	local spacing = config.targetpanelspacing
	local maxDebuffs = config.targetpanelmaxdebuffs
	local width = maxDebuffs * iconSize + (maxDebuffs + 1) * spacing
	local timerHeight = config.targetpaneltimersize + 6
	frame:SetWidth(width)
	frame:SetHeight(iconSize + timerHeight + spacing * 2)

	for i = 1, maxDebuffs do
		if not frame["debuff" .. i] then
			local icon = frame:CreateTexture(nil, "OVERLAY")
			icon:SetWidth(iconSize)
			icon:SetHeight(iconSize)
			icon:SetTexCoord(.08, .92, .08, .92)

			local timer = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			timer:SetFont(STANDARD_TEXT_FONT, config.targetpaneltimersize, "OUTLINE")
			timer:SetTextColor(1, 1, 1)
			timer:SetJustifyH("CENTER")
			timer:SetPoint("TOP", icon, "BOTTOM", 0, -1)
			timer:SetWidth(iconSize + spacing)

			icon.timer = timer
			frame["debuff" .. i] = icon
		end

		local icon = frame["debuff" .. i]
		icon:SetWidth(iconSize)
		icon:SetHeight(iconSize)
		icon.timer:SetFont(STANDARD_TEXT_FONT, config.targetpaneltimersize, "OUTLINE")
		icon.timer:SetWidth(iconSize + spacing)

		icon:ClearAllPoints()
		local x = spacing + (i - 1) * (iconSize + spacing)
		if config.targetpanelgrow == "LEFT" then
			x = width - spacing - i * iconSize - (i - 1) * spacing
		end
		icon:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -spacing)
	end

	if frame.maxBuilt and frame.maxBuilt > maxDebuffs then
		for i = maxDebuffs + 1, frame.maxBuilt do
			local icon = frame["debuff" .. i]
			if icon then
				icon:Hide()
				icon.timer:Hide()
			end
		end
	end
	frame.maxBuilt = maxDebuffs
end

local function CreateTargetDebuffPanel()
	if ui.targetDebuffPanel then
		return ui.targetDebuffPanel
	end

	local frame = CreateFrame("Frame", "CursiveTargetDebuffPanel", UIParent)
	frame:RegisterForDrag("LeftButton")
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)

	frame:SetScript("OnDragStart", function()
		if Cursive.db.profile.clickthrough then
			return
		end
		this.lock = true
		this:StartMoving()
	end)

	frame:SetScript("OnDragStop", function()
		local newAnchor = utils.GetBestAnchor(this)
		local anchor, x, y = utils.ConvertFrameAnchor(this, newAnchor)
		this:ClearAllPoints()
		this:SetPoint(anchor, UIParent, anchor, x, y)
		Cursive.db.profile.targetpanelanchor = anchor
		Cursive.db.profile.targetpanelx = x
		Cursive.db.profile.targetpanely = y
		this:StopMovingOrSizing()
		this.lock = false
	end)

	ui.targetDebuffPanel = frame
	UpdateTargetDebuffPanelFrame()
	return frame
end

local function HideTargetDebuffIcons()
	if not ui.targetDebuffPanel then
		return
	end
	local maxDebuffs = Cursive.db.profile.targetpanelmaxdebuffs
	for i = 1, maxDebuffs do
		local icon = ui.targetDebuffPanel["debuff" .. i]
		if icon then
			icon:Hide()
			icon.timer:Hide()
		end
	end
end

local function UpdateTargetDebuffPanel()
	local config = Cursive.db.profile
	if not config.targetpanelenabled then
		if ui.targetDebuffPanel then
			ui.targetDebuffPanel:Hide()
		end
		return
	end

	local frame = ui.targetDebuffPanel or CreateTargetDebuffPanel()
	if not frame then
		return
	end

	if frame.lock then
		return
	end

	local _, targetGuid = UnitExists("target")
	if not targetGuid or targetGuid == 0 then
		HideTargetDebuffIcons()
		if config.targetpanelshowbackdrop then
			frame:Show()
		else
			frame:Hide()
		end
		return
	end

	local guidCurses = Cursive.curses.guids[targetGuid]
	local display = {}
	if guidCurses then
		for _, curseData in pairs(guidCurses) do
			if curseData.currentPlayer == true and curseData.spellID and Cursive.curses.trackedCurseIds[curseData.spellID] then
				local remaining = Cursive.curses:TimeRemaining(curseData)
				if remaining >= 0 then
					table.insert(display, {data = curseData, remaining = remaining})
				end
			end
		end
	end

	table.sort(display, function(a, b)
		return a.remaining < b.remaining
	end)

	local shown = 0
	local maxDebuffs = config.targetpanelmaxdebuffs
	for i = 1, maxDebuffs do
		local icon = frame["debuff" .. i]
		local row = display[i]
		if icon and row then
			local spellMeta = Cursive.curses.trackedCurseIds[row.data.spellID]
			if spellMeta and spellMeta.texture then
				icon:SetTexture(spellMeta.texture)
				icon.timer:SetText(Cursive.FormatTimerText(row.remaining, config.targetpanelshowdecimals))
				icon:Show()
				icon.timer:Show()
				shown = shown + 1
			else
				icon:Hide()
				icon.timer:Hide()
			end
		elseif icon then
			icon:Hide()
			icon.timer:Hide()
		end
	end

	if shown > 0 or config.targetpanelshowbackdrop then
		frame:Show()
	else
		frame:Hide()
	end
end

-- Expose for hooks in ui.lua
Cursive.TargetPanel_UpdateFrame = UpdateTargetDebuffPanelFrame
Cursive.TargetPanel_HideIcons = HideTargetDebuffIcons
Cursive.TargetPanel_Update = UpdateTargetDebuffPanel

-- Register settings options
Cursive.cmdtable.args["targetdebuffpanel"] = {
	type = "group",
	name = "Target Debuff Panel",
	desc = "Movable panel that shows only your debuffs on current target.",
	order = 20,
	args = {
		["targetpanelenabled"] = {
			type = "toggle",
			name = "Enable Target Debuff Panel",
			desc = "Show a movable panel for your debuffs on current target.",
			order = 1,
			get = function()
				return Cursive.db.profile.targetpanelenabled
			end,
			set = function(v)
				Cursive.db.profile.targetpanelenabled = v
				Cursive.UpdateFramesFromConfig()
			end,
		},
		["targetpanelshowbackdrop"] = {
			type = "toggle",
			name = "Show Target Panel Background",
			desc = "Show a backdrop behind target debuff icons to help positioning.",
			order = 2,
			get = function()
				return Cursive.db.profile.targetpanelshowbackdrop
			end,
			set = function(v)
				Cursive.db.profile.targetpanelshowbackdrop = v
				Cursive.UpdateFramesFromConfig()
			end,
		},
		["targetpaneliconsize"] = {
			type = "range",
			name = "Target Debuff Icon Size",
			desc = "Size of each icon in the target debuff panel.",
			order = 10,
			min = 20,
			max = 80,
			step = 2,
			get = function()
				return Cursive.db.profile.targetpaneliconsize
			end,
			set = function(v)
				if v ~= Cursive.db.profile.targetpaneliconsize then
					Cursive.db.profile.targetpaneliconsize = v
					Cursive.UpdateFramesFromConfig()
				end
			end,
		},
		["targetpanelspacing"] = {
			type = "range",
			name = "Target Debuff Spacing",
			desc = "Spacing between target debuff icons.",
			order = 20,
			min = 0,
			max = 20,
			step = 1,
			get = function()
				return Cursive.db.profile.targetpanelspacing
			end,
			set = function(v)
				if v ~= Cursive.db.profile.targetpanelspacing then
					Cursive.db.profile.targetpanelspacing = v
					Cursive.UpdateFramesFromConfig()
				end
			end,
		},
		["targetpanelmaxdebuffs"] = {
			type = "range",
			name = "Target Debuff Max Icons",
			desc = "Maximum number of your debuffs shown for current target.",
			order = 30,
			min = 1,
			max = 20,
			step = 1,
			get = function()
				return Cursive.db.profile.targetpanelmaxdebuffs
			end,
			set = function(v)
				if v ~= Cursive.db.profile.targetpanelmaxdebuffs then
					Cursive.db.profile.targetpanelmaxdebuffs = v
					Cursive.UpdateFramesFromConfig()
				end
			end,
		},
		["targetpaneltimersize"] = {
			type = "range",
			name = "Target Debuff Timer Size",
			desc = "Text size for target debuff timers.",
			order = 40,
			min = 8,
			max = 24,
			step = 1,
			get = function()
				return Cursive.db.profile.targetpaneltimersize
			end,
			set = function(v)
				if v ~= Cursive.db.profile.targetpaneltimersize then
					Cursive.db.profile.targetpaneltimersize = v
					Cursive.UpdateFramesFromConfig()
				end
			end,
		},
		["targetpanelshowdecimals"] = {
			type = "toggle",
			name = "Target Debuff Decimals",
			desc = "Show decimals under 10 seconds in target debuff panel.",
			order = 50,
			get = function()
				return Cursive.db.profile.targetpanelshowdecimals
			end,
			set = function(v)
				Cursive.db.profile.targetpanelshowdecimals = v
			end,
		},
		["targetpanelgrow"] = {
			type = "text",
			name = "Target Debuff Growth",
			desc = "Direction for target debuff icons.",
			order = 60,
			validate = { "RIGHT", "LEFT" },
			get = function()
				return Cursive.db.profile.targetpanelgrow
			end,
			set = function(v)
				Cursive.db.profile.targetpanelgrow = v
				Cursive.UpdateFramesFromConfig()
			end,
		},
		["targetpanelscale"] = {
			type = "range",
			name = "Target Debuff Scale",
			desc = "Scale for the target debuff panel.",
			order = 70,
			min = 0.5,
			max = 2,
			step = 0.1,
			get = function()
				return Cursive.db.profile.targetpanelscale
			end,
			set = function(v)
				if v ~= Cursive.db.profile.targetpanelscale then
					Cursive.db.profile.targetpanelscale = v
					Cursive.UpdateFramesFromConfig()
				end
			end,
		},
		["resettargetpanel"] = {
			type = "execute",
			name = "Reset Target Debuff Panel",
			desc = "Move target debuff panel back to default position.",
			order = 80,
			func = function()
				Cursive.db.profile.targetpanelanchor = "CENTER"
				Cursive.db.profile.targetpanelx = 260
				Cursive.db.profile.targetpanely = -120
				Cursive.UpdateFramesFromConfig()
			end,
		},
	}
}
