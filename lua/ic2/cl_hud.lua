local I = IC2._I

local LocalPlayer = LocalPlayer
local IsValid = IsValid
local FrameNumber = FrameNumber
local ScrW = ScrW
local ScrH = ScrH

local math_Clamp = math.Clamp
local math_floor = math.floor
local math_max = math.max
local math_sin = math.sin
local math_cos = math.cos
local math_pi = math.pi

local util_TraceLine = util.TraceLine
local surface_SetDrawColor = surface.SetDrawColor
local surface_SetMaterial = surface.SetMaterial
local surface_DrawTexturedRect = surface.DrawTexturedRect
local surface_DrawPoly = surface.DrawPoly
local draw_NoTexture = draw.NoTexture

local MAT_GRAD_L = Material("vgui/gradient-l")
local MAT_GRAD_R = Material("vgui/gradient-r")
local MAT_GRAD_U = Material("vgui/gradient-u")
local MAT_GRAD_D = Material("vgui/gradient-d")

local CROSSHAIR_RANGE = 10000
local MIN_CAM_WEIGHT = 0.25
local DOT_SEGMENTS = 16
local DOT_COS = {}
local DOT_SIN = {}
local DOT_POLY_OUTER = {}
local DOT_POLY_INNER = {}

for i = 1, DOT_SEGMENTS do
	local angle = ((i - 1) / DOT_SEGMENTS) * math_pi * 2
	DOT_COS[i] = math_cos(angle)
	DOT_SIN[i] = math_sin(angle)
	DOT_POLY_OUTER[i] = {x = 0, y = 0}
	DOT_POLY_INNER[i] = {x = 0, y = 0}
end

local CROSSHAIR_FILTER = {nil, nil, nil}
local CROSSHAIR_TRACE_OUT = {}
local SCRATCH_END = Vector(0, 0, 0)

local TRACE_CROSSHAIR = {
	start = Vector(0, 0, 0),
	endpos = Vector(0, 0, 0),
	filter = CROSSHAIR_FILTER,
	mask = MASK_SHOT,
	output = CROSSHAIR_TRACE_OUT,
}

hook.Add("HUDShouldDraw", "IC2_HideCrosshair", function(name)
	if name == "CHudCrosshair" and I.IsActiveThisFrame() and I.S.drawBody and I.S.camWeight > MIN_CAM_WEIGHT then
		return false
	end
end)

hook.Add("HUDPaint", "IC2_HUDPaint", function()
	if not I.IsActiveThisFrame() then return end

	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end

	local s = I.S
	local cfg = I.CFG

	if cfg.heartbeat and s.heartIntensity > 0.01 then
		local sw, sh = ScrW(), ScrH()
		local pulseAmt = s.heartIntensity * (0.45 + 0.55 * s.heartPulse) * s.camWeight
		local alpha = math_Clamp(math_floor(pulseAmt * 150), 0, 165)

		if alpha > 0 then
			local edgeW = math_floor(sw * (0.14 + 0.06 * pulseAmt))
			local edgeH = math_floor(sh * (0.16 + 0.07 * pulseAmt))

			surface_SetDrawColor(95, 6, 8, alpha)

			surface_SetMaterial(MAT_GRAD_L)
			surface_DrawTexturedRect(0, 0, edgeW, sh)

			surface_SetMaterial(MAT_GRAD_R)
			surface_DrawTexturedRect(sw - edgeW, 0, edgeW, sh)

			surface_SetMaterial(MAT_GRAD_U)
			surface_DrawTexturedRect(0, 0, sw, edgeH)

			surface_SetMaterial(MAT_GRAD_D)
			surface_DrawTexturedRect(0, sh - edgeH, sw, edgeH)
		end
	end

	if not s.drawBody or s.camWeight < MIN_CAM_WEIGHT or not cfg.draw_dot then return end

	local eyePos = ply:EyePos()
	local aimVec = ply:GetAimVector()
	local activeWep = ply:GetActiveWeapon()

	local count = 1
	CROSSHAIR_FILTER[1] = ply
	if IsValid(activeWep) then
		count = count + 1
		CROSSHAIR_FILTER[count] = activeWep
		if activeWep.GetCarrying then
			local held = activeWep:GetCarrying()
			if IsValid(held) then
				count = count + 1
				CROSSHAIR_FILTER[count] = held
			end
		end
	end
	for i = count + 1, 3 do
		CROSSHAIR_FILTER[i] = nil
	end

	TRACE_CROSSHAIR.start:Set(eyePos)
	SCRATCH_END:Set(aimVec)
	SCRATCH_END:Mul(CROSSHAIR_RANGE)
	SCRATCH_END:Add(eyePos)
	TRACE_CROSSHAIR.endpos:Set(SCRATCH_END)

	util_TraceLine(TRACE_CROSSHAIR)

	CROSSHAIR_FILTER[1] = nil
	CROSSHAIR_FILTER[2] = nil
	CROSSHAIR_FILTER[3] = nil

	local hitPos = CROSSHAIR_TRACE_OUT.HitPos
	local scr = hitPos and hitPos:ToScreen()

	local x, y
	if scr and scr.visible then
		x = math_floor(scr.x + 0.5)
		y = math_floor(scr.y + 0.5)
	else
		x = math_floor(ScrW() * 0.5)
		y = math_floor(ScrH() * 0.5)
	end

	local sz = cfg.dot_size
	local rInner = math_max(1, sz * 0.65)
	local rOuter = rInner + 1.25
	local alpha = math_floor(195 * math_Clamp(s.camWeight, 0, 1))

	for i = 1, DOT_SEGMENTS do
		DOT_POLY_OUTER[i].x = x + DOT_COS[i] * rOuter
		DOT_POLY_OUTER[i].y = y + DOT_SIN[i] * rOuter
		DOT_POLY_INNER[i].x = x + DOT_COS[i] * rInner
		DOT_POLY_INNER[i].y = y + DOT_SIN[i] * rInner
	end

	draw_NoTexture()
	surface_SetDrawColor(0, 0, 0, math_floor(alpha * 0.6))
	surface_DrawPoly(DOT_POLY_OUTER)

	surface_SetDrawColor(255, 255, 255, alpha)
	surface_DrawPoly(DOT_POLY_INNER)
end)

hook.Add("Think", "IC2_Watchdog", function()
	local s = I.S
	local ply = LocalPlayer()
	local stale = (FrameNumber() - s.lastCalcFrame) > 2

	if not IsValid(ply) or not ply:Alive() or stale then
		if s.isHeadHiddenThisPass then
			I.RestoreHeadPass(false)
		end
		if s.windSoundPatch or s.heartSoundPatch then
			I.StopAllSounds()
		end
		if stale and s.camWeight > 0 then
			s.camWeight = 0
			I.ResetDynamicState(nil, IsValid(ply) and ply:Health() or 100)
		end
	end
end)

hook.Add("ShutDown", "IC2_ShutDown", function()
	I.RestoreHeadPass(false)
	I.StopAllSounds()
end)

hook.Add("OnReloaded", "IC2_OnReloaded", function()
	I.RestoreHeadPass(false)
	I.StopAllSounds()
end)
