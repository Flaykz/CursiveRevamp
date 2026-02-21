if not Cursive.superwow then
	return
end

local ui = Cursive.ui

local function GetComboTexturePath()
	return "Interface\\AddOns\\Cursive\\img\\orb"
end

local function UpdateComboCenterOverlayFrame()
	if not ui.comboCenterOverlay then
		return
	end

	local config = Cursive.db.profile
	local frame = ui.comboCenterOverlay
	frame:EnableMouse(not config.clickthrough)
	frame:SetScale(config.combocenteroverlayscale)
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", UIParent, "CENTER", config.combocenteroverlayx, config.combocenteroverlayy)

	local size = config.combocenteroverlaypointsize
	local spacing = config.combocenteroverlayspacing
	local totalHeight = (5 * size) + (4 * spacing)
	frame.basePointSize = size
	frame:SetWidth(size + 20)
	frame:SetHeight(totalHeight + 20)

	for i = 1, 5 do
		if not frame.points[i] then
			local glow = frame:CreateTexture(nil, "BACKGROUND")
			glow:SetTexture("Interface\\AddOns\\Cursive\\img\\orb_glow")
			glow:SetBlendMode("ADD")
			frame.glows[i] = glow

			local point = frame:CreateTexture(nil, "OVERLAY")
			point:SetTexture(GetComboTexturePath())
			point:SetBlendMode("BLEND")
			frame.points[i] = point
		end

		local y
		if config.combocenteroverlaygrow == "DOWN" then
			y = -10 - (i - 1) * (size + spacing)
		else
			y = -10 - (5 - i) * (size + spacing)
		end

		local point = frame.points[i]
		point:SetTexture(GetComboTexturePath())
		point:SetWidth(size)
		point:SetHeight(size)
		point:ClearAllPoints()
		point:SetPoint("TOP", frame, "TOP", 0, y)

		local glow = frame.glows[i]
		glow:SetWidth(size * 2)
		glow:SetHeight(size * 2)
		glow:ClearAllPoints()
		glow:SetPoint("CENTER", point, "CENTER", 0, 0)
	end
end

local function CreateComboCenterOverlay()
	if ui.comboCenterOverlay then
		return ui.comboCenterOverlay
	end

	local frame = CreateFrame("Frame", "CursiveCenterComboOverlay", UIParent)
	frame.points = {}
	frame.glows = {}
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
		this:StopMovingOrSizing()
		local cx, cy = this:GetCenter()
		local px, py = UIParent:GetCenter()
		local x = math.floor(cx - px)
		local y = math.floor(cy - py)
		this:ClearAllPoints()
		this:SetPoint("CENTER", UIParent, "CENTER", x, y)
		Cursive.db.profile.combocenteroverlayx = x
		Cursive.db.profile.combocenteroverlayy = y
		this.lock = false
	end)

	ui.comboCenterOverlay = frame
	UpdateComboCenterOverlayFrame()
	return frame
end

local function UpdateComboCenterOverlay()
	local config = Cursive.db.profile
	if not config.combocenteroverlayenabled then
		if ui.comboCenterOverlay then
			ui.comboCenterOverlay:Hide()
		end
		return
	end

	local frame = ui.comboCenterOverlay or CreateComboCenterOverlay()
	if not frame or frame.lock then
		return
	end

	local hasTarget = UnitExists("target")
	local cp = 0
	if GetComboPoints then
		cp = GetComboPoints() or 0
	end

	local show = hasTarget and (cp > 0 or config.combocenteroverlayshowalways)
	if not show then
		for i = 1, 5 do
			frame.points[i]:Hide()
			frame.glows[i]:Hide()
		end
		frame:Hide()
		return
	end

	-- Couleurs actives par point : vert / vert / jaune / rouge / rouge
	local activeColors = {
		{0.2, 1.0, 0.15},
		{0.2, 1.0, 0.15},
		{1.0, 0.95, 0.0},
		{1.0, 0.2, 0.05},
		{1.0, 0.0, 0.0},
	}

	for i = 1, 5 do
		local point = frame.points[i]
		local glow = frame.glows[i]
		local pointScale = 1
		local pointAlpha = 1
		local cr, cg, cb = activeColors[i][1], activeColors[i][2], activeColors[i][3]
		if i <= cp then
			point:SetVertexColor(cr, cg, cb)
			if config.combocenteroverlaypulse and i == cp then
				local speed = config.combocenteroverlaypulsespeed or 4
				local amount = config.combocenteroverlaypulseamount or 0.2
				local wave = (sin(GetTime() * speed * 6.2831853) + 1) / 2
				pointScale = 1 + (amount * wave)
				pointAlpha = 0.8 + (0.2 * wave)
				glow:SetVertexColor(cr, cg, cb, 0.7 + (0.3 * wave))
			else
				glow:SetVertexColor(cr * 0.9, cg * 0.9, cb * 0.9, 0.85)
			end
			local size = (config.combocenteroverlaypointsize or 40) * pointScale
			point:SetWidth(size)
			point:SetHeight(size)
			point:SetAlpha(pointAlpha)
			glow:SetWidth(size * 2)
			glow:SetHeight(size * 2)
			glow:Show()
			point:Show()
		else
			glow:Hide()
			point:Hide()
		end
	end

	frame:Show()
end

-- Expose for hooks in ui.lua
Cursive.ComboOverlay_UpdateFrame = UpdateComboCenterOverlayFrame
Cursive.ComboOverlay_Update = UpdateComboCenterOverlay

-- Register settings options
Cursive.cmdtable.args["combocenteroverlay"] = {
	type = "group",
	name = "Combo Overlay",
	desc = "Stylized center-screen combo point textures.",
	order = 21,
	args = {
		["combocenteroverlayenabled"] = {
			type = "toggle",
			name = "Enable Center Combo Overlay",
			desc = "Show stylized combo points near the center of the screen.",
			order = 1,
			get = function()
				return Cursive.db.profile.combocenteroverlayenabled
			end,
			set = function(v)
				Cursive.db.profile.combocenteroverlayenabled = v
				Cursive.UpdateFramesFromConfig()
			end,
		},
		["combocenteroverlayshowalways"] = {
			type = "toggle",
			name = "Show Overlay At 0 CP",
			desc = "Keep dim combo points visible even at 0 combo points.",
			order = 2,
			get = function()
				return Cursive.db.profile.combocenteroverlayshowalways
			end,
			set = function(v)
				Cursive.db.profile.combocenteroverlayshowalways = v
			end,
		},
		["combocenteroverlaypointsize"] = {
			type = "range",
			name = "Center Point Size",
			desc = "Size of center overlay combo textures.",
			order = 10,
			min = 20,
			max = 80,
			step = 2,
			get = function()
				return Cursive.db.profile.combocenteroverlaypointsize
			end,
			set = function(v)
				if v ~= Cursive.db.profile.combocenteroverlaypointsize then
					Cursive.db.profile.combocenteroverlaypointsize = v
					Cursive.UpdateFramesFromConfig()
				end
			end,
		},
		["combocenteroverlayspacing"] = {
			type = "range",
			name = "Center Point Spacing",
			desc = "Vertical spacing between center combo textures.",
			order = 20,
			min = 0,
			max = 20,
			step = 1,
			get = function()
				return Cursive.db.profile.combocenteroverlayspacing
			end,
			set = function(v)
				if v ~= Cursive.db.profile.combocenteroverlayspacing then
					Cursive.db.profile.combocenteroverlayspacing = v
					Cursive.UpdateFramesFromConfig()
				end
			end,
		},
		["combocenteroverlaygrow"] = {
			type = "text",
			name = "Center Growth",
			desc = "Direction for vertical combo bar.",
			order = 30,
			validate = { "UP", "DOWN" },
			get = function()
				return Cursive.db.profile.combocenteroverlaygrow
			end,
			set = function(v)
				Cursive.db.profile.combocenteroverlaygrow = v
				Cursive.UpdateFramesFromConfig()
			end,
		},
		["combocenteroverlaypulse"] = {
			type = "toggle",
			name = "Pulse Active Combo Point",
			desc = "Animate the latest active combo point.",
			order = 50,
			get = function()
				return Cursive.db.profile.combocenteroverlaypulse
			end,
			set = function(v)
				Cursive.db.profile.combocenteroverlaypulse = v
			end,
		},
		["combocenteroverlaypulsespeed"] = {
			type = "range",
			name = "Pulse Speed",
			desc = "Speed of combo point pulse animation.",
			order = 60,
			min = 1,
			max = 10,
			step = 0.5,
			get = function()
				return Cursive.db.profile.combocenteroverlaypulsespeed
			end,
			set = function(v)
				Cursive.db.profile.combocenteroverlaypulsespeed = v
			end,
		},
		["combocenteroverlaypulseamount"] = {
			type = "range",
			name = "Pulse Amount",
			desc = "How strong the pulse size effect is.",
			order = 70,
			min = 0.05,
			max = 0.5,
			step = 0.01,
			get = function()
				return Cursive.db.profile.combocenteroverlaypulseamount
			end,
			set = function(v)
				Cursive.db.profile.combocenteroverlaypulseamount = v
			end,
		},
		["combocenteroverlayscale"] = {
			type = "range",
			name = "Center Overlay Scale",
			desc = "Scale of center combo overlay.",
			order = 80,
			min = 0.5,
			max = 2,
			step = 0.1,
			get = function()
				return Cursive.db.profile.combocenteroverlayscale
			end,
			set = function(v)
				if v ~= Cursive.db.profile.combocenteroverlayscale then
					Cursive.db.profile.combocenteroverlayscale = v
					Cursive.UpdateFramesFromConfig()
				end
			end,
		},
		["resetcombocenteroverlay"] = {
			type = "execute",
			name = "Reset Center Combo Overlay",
			desc = "Reset center combo overlay position.",
			order = 90,
			func = function()
				Cursive.db.profile.combocenteroverlayx = 0
				Cursive.db.profile.combocenteroverlayy = -30
				Cursive.UpdateFramesFromConfig()
			end,
		},
	}
}
