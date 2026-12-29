local I = IC2._I

local LocalPlayer = LocalPlayer
local IsValid = IsValid
local FrameTime = FrameTime
local ScrW = ScrW
local ScrH = ScrH

local math_Clamp = math.Clamp
local math_floor = math.floor
local math_max = math.max
local math_exp = math.exp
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
local DOT_DIST_SMOOTH_RATE = 45
local DOT_DIST_SNAP_THRESHOLD = 40
local MIN_CAM_WEIGHT = 0.05
local DOT_SEGMENTS = 16
local DOT_COS = {}
local DOT_SIN = {}
local DOT_POLY_OUTER = {}
local DOT_POLY_INNER = {}

local DOT_COLORS = {
	[0] = {255, 255, 255},
	[1] = {80, 255, 110},
	[2] = {255, 195, 65},
	[3] = {80, 235, 255},
	[4] = {255, 75, 75},
}

local screenW = ScrW()
local screenH = ScrH()
local smoothDotDist = CROSSHAIR_RANGE
local lastDotFrame = -10
local lastDotWep = nil
local lastDotPos = Vector(0, 0, 0)
local isFiniteNumber = I.IsFiniteNumber
local isfunction = isfunction
local cam_Start3D = cam.Start3D
local cam_End3D = cam.End3D
local FrameNumber = FrameNumber

hook.Add("OnScreenSizeChanged", "IC2_ScreenSizeCache", function()
	screenW = ScrW()
	screenH = ScrH()
end)

for i = 1, DOT_SEGMENTS do
	local angle = (i - 1) / DOT_SEGMENTS * math_pi * 2
	DOT_COS[i] = math_cos(angle)
	DOT_SIN[i] = math_sin(angle)
	DOT_POLY_OUTER[i] = {x = 0, y = 0}
	DOT_POLY_INNER[i] = {x = 0, y = 0}
end

local crosshairFilter = {nil, nil, nil, nil}
local crosshairTraceOut = {}
local scratchProj = Vector(0, 0, 0)
local scratchEnd = Vector(0, 0, 0)

local traceCrosshair = {
	start = Vector(0, 0, 0),
	endpos = Vector(0, 0, 0),
	filter = crosshairFilter,
	mask = MASK_SHOT,
	output = crosshairTraceOut,
}

hook.Add("HUDShouldDraw", "IC2_HideCrosshair", function(name)
	if name ~= "CHudCrosshair" then return end
	if not I.IsActiveThisFrame then return end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end
	if I.IsActiveThisFrame() and I.S.drawBody and I.S.camWeight >= MIN_CAM_WEIGHT and I.CFG.draw_dot then
		return false
	end
end)

local function drawHeartbeatVignette(s)
	local pulseAmt = s.heartIntensity * (0.45 + 0.55 * s.heartPulse) * s.camWeight
	local alpha = math_Clamp(math_floor(pulseAmt * 150), 0, 165)
	if alpha <= 0 then return end

	local edgeW = math_floor(screenW * (0.14 + 0.06 * pulseAmt))
	local edgeH = math_floor(screenH * (0.16 + 0.07 * pulseAmt))
	local midW = math_max(0, screenW - edgeW * 2)

	surface_SetDrawColor(95, 6, 8, alpha)

	surface_SetMaterial(MAT_GRAD_L)
	surface_DrawTexturedRect(0, 0, edgeW, screenH)

	surface_SetMaterial(MAT_GRAD_R)
	surface_DrawTexturedRect(screenW - edgeW, 0, edgeW, screenH)

	surface_SetMaterial(MAT_GRAD_U)
	surface_DrawTexturedRect(edgeW, 0, midW, edgeH)

	surface_SetMaterial(MAT_GRAD_D)
	surface_DrawTexturedRect(edgeW, screenH - edgeH, midW, edgeH)
end

local function drawAimDot(ply, s, cfg)
	local shootPos = ply:GetShootPos()
	local aimVec = ply:GetAimVector()
	local activeWep = ply:GetActiveWeapon()
	local veh = ply:GetVehicle()

	local count = 1
	crosshairFilter[1] = ply
	if IsValid(activeWep) then
		count = count + 1
		crosshairFilter[count] = activeWep
		if isfunction(activeWep.GetCarrying) then
			local ok, held = pcall(activeWep.GetCarrying, activeWep)
			if ok and IsValid(held) then
				count = count + 1
				crosshairFilter[count] = held
			end
		end
	end
	if IsValid(veh) then
		count = count + 1
		crosshairFilter[count] = veh
	end
	for i = count + 1, 4 do
		crosshairFilter[i] = nil
	end

	traceCrosshair.start:Set(shootPos)
	scratchEnd:Set(aimVec)
	scratchEnd:Mul(CROSSHAIR_RANGE)
	scratchEnd:Add(shootPos)
	traceCrosshair.endpos:Set(scratchEnd)

	util_TraceLine(traceCrosshair)

	for i = 1, 4 do
		crosshairFilter[i] = nil
	end

	-- Snap across depth edges so bullet hit point never lags behind rapid flicks
	local minDist = 20
	local rawDist = CROSSHAIR_RANGE
	if not crosshairTraceOut.StartSolid and crosshairTraceOut.Hit and crosshairTraceOut.HitPos then
		rawDist = math_max(minDist, crosshairTraceOut.HitPos:Distance(shootPos))
	end

	local curFrame = FrameNumber()
	local needReset = (curFrame - lastDotFrame) > 2
		or activeWep ~= lastDotWep
		or shootPos:DistToSqr(lastDotPos) > 10000
		or math.abs(rawDist - smoothDotDist) > DOT_DIST_SNAP_THRESHOLD
	lastDotFrame = curFrame
	lastDotWep = activeWep
	lastDotPos:Set(shootPos)

	if needReset then
		smoothDotDist = rawDist
	else
		local dt = math_Clamp(FrameTime(), 0.001, 0.05)
		local alphaDamp = 1 - math_exp(-DOT_DIST_SMOOTH_RATE * dt)
		smoothDotDist = smoothDotDist + (rawDist - smoothDotDist) * alphaDamp
	end

	scratchProj:Set(aimVec)
	scratchProj:Mul(math_max(minDist, smoothDotDist))
	scratchProj:Add(shootPos)

	-- Wrap ToScreen in default 3D context to avoid GMod Bug #1404 after custom cam.Start3D passes
	cam_Start3D()
	local scr = scratchProj:ToScreen()
	cam_End3D()
	if not scr or not scr.visible or not isFiniteNumber(scr.x) or not isFiniteNumber(scr.y) then
		return
	end

	local resScale = math_max(screenH, 1) / 1080
	local rInner = math_max(1, cfg.dot_size * 0.5 * resScale)
	local rOuter = rInner + math_max(1, 1.2 * resScale)
	if scr.x < -rOuter or scr.x > screenW + rOuter or scr.y < -rOuter or scr.y > screenH + rOuter then
		return
	end

	local x = math_floor(scr.x + 0.5)
	local y = math_floor(scr.y + 0.5)
	local alpha = math_floor(195 * math_Clamp((s.camWeight - MIN_CAM_WEIGHT) / 0.35, 0, 1))
	local col = DOT_COLORS[cfg.dot_style] or DOT_COLORS[0]

	for i = 1, DOT_SEGMENTS do
		DOT_POLY_OUTER[i].x = x + DOT_COS[i] * rOuter
		DOT_POLY_OUTER[i].y = y + DOT_SIN[i] * rOuter
		DOT_POLY_INNER[i].x = x + DOT_COS[i] * rInner
		DOT_POLY_INNER[i].y = y + DOT_SIN[i] * rInner
	end

	draw_NoTexture()
	surface_SetDrawColor(0, 0, 0, math_floor(alpha * 0.6))
	surface_DrawPoly(DOT_POLY_OUTER)

	surface_SetDrawColor(col[1], col[2], col[3], alpha)
	surface_DrawPoly(DOT_POLY_INNER)
end

hook.Add("HUDPaint", "IC2_HUDPaint", function()
	if not I.IsActiveThisFrame or not I.IsActiveThisFrame() then return end

	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end

	local s = I.S
	local cfg = I.CFG

	if cfg.heartbeat and s.heartIntensity > 0.01 then
		drawHeartbeatVignette(s)
	end

	if s.drawBody and s.camWeight >= MIN_CAM_WEIGHT and cfg.draw_dot then
		drawAimDot(ply, s, cfg)
	end
end)
