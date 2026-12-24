local I = IC2._I
local NET = I.NET
local CFG = I.CFG
local getImmerseState = I.GetImmerseState
local shouldHideViewModel = I.ShouldHideViewModel

local LocalPlayer = LocalPlayer
local IsValid = IsValid
local FrameTime = FrameTime
local FrameNumber = FrameNumber
local CurTime = CurTime
local Lerp = Lerp
local CreateSound = CreateSound
local Vector = Vector
local Angle = Angle

local math_Approach = math.Approach
local math_Clamp = math.Clamp
local math_exp = math.exp
local math_sin = math.sin
local math_cos = math.cos
local math_tan = math.tan
local math_abs = math.abs
local math_max = math.max
local math_min = math.min
local math_random = math.random
local math_pi = math.pi
local math_huge = math.huge
local math_AngleDifference = math.AngleDifference
local WorldToLocal = WorldToLocal
local LocalToWorld = LocalToWorld

local bit_band = bit.band
local string_find = string.find
local string_lower = string.lower
local util_TraceHull = util.TraceHull
local render_GetRenderTarget = render.GetRenderTarget

local STUDIO_SHADOW_FLAG = STUDIO_SHADOWDEPTHTEXTURE or 1073741824
local STUDIO_SSAO_FLAG = STUDIO_SSAODEPTHTEXTURE or 134217728
local DEG2RAD_HALF = math_pi / 360
local SOUND_WIND_LOOP = "ambient/levels/canals/tunnel_wind_loop1.wav"
local SOUND_HEARTBEAT_LOOP = "player/heartbeat1.wav"
local SOUND_UPDATE_INTERVAL = 0.065
local SOUND_VOL_DELTA = 0.015
local SOUND_PITCH_DELTA = 1.0

local FLINCH_FALLBACK_SUPPRESS = 0.35
local MAX_SHAKE_DIST = 12
local MAX_SHAKE_DIST_SQR = MAX_SHAKE_DIST * MAX_SHAKE_DIST
local REALISM_FADE_START_DEG = 28
local REALISM_FADE_SPAN_DEG = 22
local REALISM_MAX_PITCH = 3.5
local REALISM_MAX_YAW = 3.5
local REALISM_MAX_ROLL = 4.0
local EYE_OFFSET_MAX_XY = 14
local EYE_OFFSET_MAX_Z = 10
local EYE_OFFSET_SMOOTH_RATE = 20
local ADS_VM_HANDOFF_THRESHOLD = 0.03
local ADS_VM_MATCH_END = 0.85

-- Non-zero uniform scale preserves an invertible bone matrix (avoids NaN shadow/render artifacts)
local VEC_HIDE = Vector(0.001, 0.001, 0.001)
local HULL_SIZE = 3.5
local HULL_MINS = Vector(-HULL_SIZE, -HULL_SIZE, -HULL_SIZE)
local HULL_MAXS = Vector(HULL_SIZE, HULL_SIZE, HULL_SIZE)
local CAM_BLOCK_FADE_RATE = 6

local HEAD_BONE_CANDIDATES = {
	"ValveBiped.Bip01_Head1",
	"ValveBiped.Bip01_Head",
	"bip_head",
	"Bip01_Head1",
	"Bip01_Head",
	"Head",
	"head",
}

local EYE_ATT_CANDIDATES = {
	"eyes",
	"eyes_attachment",
	"head",
}

local S = {
	camWeight = 0,
	camBlocked = false,
	blockFade = false,
	lastCalcFrame = -10,
	drawBody = false,
	hideVM = false,
	inWeaponCalcView = false,
	inADSHandoff = false,
	lastAimProgress = 0,
	hasContinuousADS = false,
	hasEyeOff = false,
	smoothEyeOff = Vector(0, 0, 0),
	smoothHeadP = 0,
	smoothHeadY = 0,
	smoothHeadR = 0,

	-- Captured camera-local 3D worldmodel pose for seamless FOV-compensated WM <-> VM ADS handoff
	wmValid = false,
	wmRefWep = nil,
	wmRefModel = "",
	wmRefWorldFov = 90,
	wmScale = 1,
	wmLocalPos = Vector(0, 0, 0),
	wmLocalCenter = Vector(0, 0, 0),
	wmLocalAng = Angle(0, 0, 0),
	vmMatchLocalPos = Vector(0, 0, 0),
	vmBlendPos = Vector(0, 0, 0),
	vmBlendAng = Angle(0, 0, 0),

	lastModel = "",
	headBone = nil,
	headSubtree = {},
	eyeAttID = nil,

	isHeadHiddenThisPass = false,
	hiddenHeadPly = nil,
	hiddenHeadBone = nil,
	hiddenHeadModel = "",
	savedHeadScale = Vector(1, 1, 1),

	lastEyeYaw = 0,
	currentTurnRoll = 0,
	currentStrafeRoll = 0,

	wasOnGround = true,
	lastVelZ = 0,
	landingDip = 0,
	landingDipTarget = 0,

	breathPhase = 0,
	breathScale = 1,

	smoothVel = Vector(0, 0, 0),
	lastSmoothVel = Vector(0, 0, 0),
	hasVelSample = false,
	currentGforcePitch = 0,

	footstepPhase = 0,
	bobWeight = 0,
	currentSpeedFOV = 0,

	lastHealth = 100,
	lastNetFlinchTime = -10,
	flinchIntensity = 0,
	flinchPitch = 0,
	flinchYaw = 0,
	flinchRoll = 0,

	nextSaccade = 0,
	targetSaccadePitch = 0,
	targetSaccadeYaw = 0,
	saccadePitch = 0,
	saccadeYaw = 0,

	heartPhase = 0,
	heartIntensity = 0,
	heartPulse = 0,
	heartSoundPatch = nil,
	heartVolume = 0,
	heartLastUpdate = 0,
	heartLastSentVol = -1,
	heartLastSentPitch = -1,

	windSoundPatch = nil,
	windVolume = 0,
	windLastUpdate = 0,
	windLastSentVol = -1,
	windLastSentPitch = -1,
}

I.S = S

local SCRATCH = {
	eyePos = Vector(0, 0, 0),
	camPos = Vector(0, 0, 0),
	shakePos = Vector(0, 0, 0),
	accel = Vector(0, 0, 0),
	targetAng = Angle(0, 0, 0),
	desiredAng = Angle(0, 0, 0),
}

local CAM_FILTER = {nil, nil, nil}
local CAM_TRACE_OUT = {}

local TRACE_CAM = {
	start = Vector(0, 0, 0),
	endpos = Vector(0, 0, 0),
	mins = HULL_MINS,
	maxs = HULL_MAXS,
	filter = CAM_FILTER,
	mask = MASK_SOLID,
	output = CAM_TRACE_OUT,
}

local VIEW_DATA = {
	origin = Vector(0, 0, 0),
	angles = Angle(0, 0, 0),
	fov = 90,
	znear = 2.0,
	drawviewer = true,
}

local function damp(rate, dt)
	return 1 - math_exp(-rate * dt)
end

local function smoothStep(t)
	local w = math_Clamp(t, 0, 1)
	return w * w * (3 - 2 * w)
end

local function lerpVectorInPlace(outVec, alpha, fromVec, toVec)
	outVec.x = fromVec.x + (toVec.x - fromVec.x) * alpha
	outVec.y = fromVec.y + (toVec.y - fromVec.y) * alpha
	outVec.z = fromVec.z + (toVec.z - fromVec.z) * alpha
end

local function lerpAngleInPlace(outAng, alpha, fromAng, toAng)
	outAng.p = fromAng.p + math_AngleDifference(toAng.p, fromAng.p) * alpha
	outAng.y = fromAng.y + math_AngleDifference(toAng.y, fromAng.y) * alpha
	outAng.r = fromAng.r + math_AngleDifference(toAng.r, fromAng.r) * alpha
	outAng:Normalize()
end

local function isActiveThisFrame()
	return (FrameNumber() - S.lastCalcFrame) <= 1
end

local function stopWindSound()
	if S.windSoundPatch then
		S.windSoundPatch:Stop()
		S.windSoundPatch = nil
	end
	S.windVolume = 0
	S.windLastUpdate = 0
	S.windLastSentVol = -1
	S.windLastSentPitch = -1
end

local function stopHeartbeatSound()
	if S.heartSoundPatch then
		S.heartSoundPatch:Stop()
		S.heartSoundPatch = nil
	end
	S.heartVolume = 0
	S.heartLastUpdate = 0
	S.heartLastSentVol = -1
	S.heartLastSentPitch = -1
end

local function stopAllSounds()
	stopWindSound()
	stopHeartbeatSound()
end

local function restoreHeadPass(_)
	if not S.isHeadHiddenThisPass then return end
	S.isHeadHiddenThisPass = false

	local ply = S.hiddenHeadPly
	local bone = S.hiddenHeadBone
	if IsValid(ply) and bone and ply:GetModel() == S.hiddenHeadModel and bone < ply:GetBoneCount() then
		ply:ManipulateBoneScale(bone, S.savedHeadScale)
		ply:InvalidateBoneCache()
	end

	S.hiddenHeadPly = nil
	S.hiddenHeadBone = nil
	S.hiddenHeadModel = ""
end

local function collapseHeadSubtree(ply)
	local subtree = S.headSubtree
	local count = #subtree
	if count == 0 then return end

	local headMat = ply:GetBoneMatrix(subtree[1])
	if not headMat then return end

	local headPos = headMat:GetTranslation()
	headMat:SetScale(VEC_HIDE)
	ply:SetBoneMatrix(subtree[1], headMat)

	for i = 2, count do
		local bone = subtree[i]
		local childMat = ply:GetBoneMatrix(bone)
		if childMat then
			childMat:SetScale(VEC_HIDE)
			childMat:SetTranslation(headPos)
			ply:SetBoneMatrix(bone, childMat)
		end
	end
end

local function resetDynamicState(angles, health)
	if angles then
		S.lastEyeYaw = angles.y
	end
	S.drawBody = false
	S.hideVM = false
	S.camBlocked = false
	S.blockFade = false
	S.inADSHandoff = false
	S.lastAimProgress = 0
	S.hasContinuousADS = false
	S.hasEyeOff = false
	S.smoothEyeOff:Zero()
	S.smoothHeadP = 0
	S.smoothHeadY = 0
	S.smoothHeadR = 0

	S.currentTurnRoll = 0
	S.currentStrafeRoll = 0

	S.wasOnGround = true
	S.lastVelZ = 0
	S.landingDip = 0
	S.landingDipTarget = 0

	S.breathScale = 1
	S.smoothVel:Zero()
	S.lastSmoothVel:Zero()
	S.hasVelSample = false
	S.currentGforcePitch = 0

	S.footstepPhase = 0
	S.bobWeight = 0
	S.currentSpeedFOV = 0

	S.flinchIntensity = 0
	S.flinchPitch = 0
	S.flinchYaw = 0
	S.flinchRoll = 0

	S.targetSaccadePitch = 0
	S.targetSaccadeYaw = 0
	S.saccadePitch = 0
	S.saccadeYaw = 0

	S.heartIntensity = 0
	S.heartPulse = 0

	if health ~= nil then
		S.lastHealth = health
	end
end

I.IsActiveThisFrame = isActiveThisFrame
I.RestoreHeadPass = restoreHeadPass
I.StopAllSounds = stopAllSounds
I.ResetDynamicState = resetDynamicState

local function updateModelCache(ply)
	local mdl = ply:GetModel()
	if mdl == S.lastModel then
		return S.headBone
	end

	restoreHeadPass(false)
	S.lastModel = mdl
	S.headBone = nil
	S.headSubtree = {}
	S.eyeAttID = nil

	for i = 1, #HEAD_BONE_CANDIDATES do
		local id = ply:LookupBone(HEAD_BONE_CANDIDATES[i])
		if id and id >= 0 then
			S.headBone = id
			break
		end
	end

	if not S.headBone then
		local count = ply:GetBoneCount()
		for i = 0, count - 1 do
			local name = ply:GetBoneName(i)
			if name and string_find(string_lower(name), "head", 1, true) then
				S.headBone = i
				break
			end
		end
	end

	-- Pre-cache the head bone and its recursive children so PrePlayerDraw can collapse ONLY the head
	-- via SetBoneMatrix without ever calling InvalidateBoneCache/SetupBones (preserving ARC9 TPIK / IK arms)
	if S.headBone and S.headBone >= 0 then
		local subtree = S.headSubtree
		local seen = {[S.headBone] = true}
		subtree[1] = S.headBone
		local readIdx = 1
		local writeIdx = 1

		while readIdx <= writeIdx do
			local parent = subtree[readIdx]
			readIdx = readIdx + 1
			local children = ply:GetChildBones(parent)
			if children then
				for i = 1, #children do
					local child = children[i]
					if child and child >= 0 and not seen[child] then
						seen[child] = true
						writeIdx = writeIdx + 1
						subtree[writeIdx] = child
					end
				end
			end
		end
	end

	for i = 1, #EYE_ATT_CANDIDATES do
		local att = ply:LookupAttachment(EYE_ATT_CANDIDATES[i])
		if att and att > 0 then
			S.eyeAttID = att
			break
		end
	end

	return S.headBone
end

local function triggerFlinch(damage, dirFwd, dirRight)
	local strength = math_Clamp(damage * 0.08, 0.25, 2.2)
	S.flinchIntensity = math_Clamp(S.flinchIntensity + strength, 0, 2.5)

	if dirFwd == 0 and dirRight == 0 then
		S.flinchPitch = 2.4 + math_random() * 1.4
		S.flinchYaw = (math_random() - 0.5) * 2.2
		S.flinchRoll = (math_random() - 0.5) * 3.5
	else
		-- Hit from front pitches head back (-pitch), hit from right rolls head left (-roll)
		S.flinchPitch = -dirFwd * 3.4 + (math_random() - 0.5) * 0.8
		S.flinchYaw = -dirRight * 2.2 + (math_random() - 0.5) * 0.6
		S.flinchRoll = -dirRight * 4.2 + (math_random() - 0.5) * 0.8
	end
end

net.Receive(NET.FLINCH, function()
	local amount = net.ReadFloat()
	local dirFwd = net.ReadInt(8) / 127
	local dirRight = net.ReadInt(8) / 127

	if amount ~= amount or amount == math_huge or amount == -math_huge or amount < 0 then return end

	S.lastNetFlinchTime = CurTime()
	if not CFG.flinch or S.camWeight <= 0.05 then return end

	local ply = LocalPlayer()
	if IsValid(ply) and ply:Alive() then
		S.lastHealth = ply:Health()
	end

	triggerFlinch(amount, dirFwd, dirRight)
end)

local function updateHeartbeatAudio(ply, now, dt, active, curHealth)
	if active then
		local severity = math_Clamp((26 - curHealth) / 25, 0, 1)
		S.heartIntensity = Lerp(damp(4, dt), S.heartIntensity, severity)

		local beatsPerSec = 1.15 + severity * 0.85
		S.heartPhase = (S.heartPhase + dt * beatsPerSec) % 1.0

		local d1 = (S.heartPhase - 0.1) * 16
		local d2 = (S.heartPhase - 0.28) * 18
		local beat = math_exp(-d1 * d1) + 0.55 * math_exp(-d2 * d2)
		S.heartPulse = math_Clamp(beat, 0, 1)

		local targetHeartVol = (0.15 + 0.35 * S.heartIntensity) * S.camWeight
		S.heartVolume = math_Approach(S.heartVolume, targetHeartVol, dt * 1.5)

		if S.heartVolume > 0.01 then
			local pitch = 92 + S.heartIntensity * 26
			if not S.heartSoundPatch or not S.heartSoundPatch:IsPlaying() then
				if S.heartSoundPatch then
					S.heartSoundPatch:Stop()
					S.heartSoundPatch = nil
				end
				local patch = CreateSound(ply, SOUND_HEARTBEAT_LOOP)
				if patch then
					patch:SetSoundLevel(0)
					patch:PlayEx(S.heartVolume, pitch)
					S.heartSoundPatch = patch
					S.heartLastUpdate = now
					S.heartLastSentVol = S.heartVolume
					S.heartLastSentPitch = pitch
				end
			elseif (now - S.heartLastUpdate) >= SOUND_UPDATE_INTERVAL
				or math_abs(S.heartVolume - S.heartLastSentVol) > SOUND_VOL_DELTA
				or math_abs(pitch - S.heartLastSentPitch) > SOUND_PITCH_DELTA then
				S.heartSoundPatch:ChangeVolume(S.heartVolume, SOUND_UPDATE_INTERVAL)
				S.heartSoundPatch:ChangePitch(pitch, SOUND_UPDATE_INTERVAL)
				S.heartLastUpdate = now
				S.heartLastSentVol = S.heartVolume
				S.heartLastSentPitch = pitch
			end
		elseif S.heartSoundPatch then
			stopHeartbeatSound()
		end

		return -(S.heartIntensity * 1.4 + S.heartPulse * S.heartIntensity * 2.2)
	end

	S.heartIntensity = Lerp(damp(5, dt), S.heartIntensity, 0)
	S.heartPulse = Lerp(damp(8, dt), S.heartPulse, 0)

	if S.heartSoundPatch then
		S.heartVolume = math_Approach(S.heartVolume, 0, dt * 2.0)
		if S.heartVolume <= 0.01 or not S.heartSoundPatch:IsPlaying() then
			stopHeartbeatSound()
		elseif (now - S.heartLastUpdate) >= SOUND_UPDATE_INTERVAL
			or math_abs(S.heartVolume - S.heartLastSentVol) > SOUND_VOL_DELTA then
			S.heartSoundPatch:ChangeVolume(S.heartVolume, SOUND_UPDATE_INTERVAL)
			S.heartLastUpdate = now
			S.heartLastSentVol = S.heartVolume
		end
	end

	return 0
end

local function updateWindAudio(ply, now, dt, totalSpeed, underwater, noclip)
	if not CFG.wind_rush or S.camWeight <= 0.1 or underwater or noclip then
		if S.windSoundPatch then
			stopWindSound()
		end

		return
	end

	local targetVol = totalSpeed > 350 and math_Clamp((totalSpeed - 350) / 420, 0, 0.45) or 0
	S.windVolume = math_Approach(S.windVolume, targetVol, dt * 2.2)

	if S.windVolume <= 0.01 then
		if S.windSoundPatch then
			stopWindSound()
		end

		return
	end

	local playVol = S.windVolume * S.camWeight
	local pitch = 90 + math_Clamp((totalSpeed - 350) * 0.04, 0, 35)

	if not S.windSoundPatch or not S.windSoundPatch:IsPlaying() then
		if S.windSoundPatch then
			S.windSoundPatch:Stop()
			S.windSoundPatch = nil
		end
		local patch = CreateSound(ply, SOUND_WIND_LOOP)
		if patch then
			patch:SetSoundLevel(0)
			patch:PlayEx(playVol, pitch)
			S.windSoundPatch = patch
			S.windLastUpdate = now
			S.windLastSentVol = playVol
			S.windLastSentPitch = pitch
		end
	elseif (now - S.windLastUpdate) >= SOUND_UPDATE_INTERVAL
		or math_abs(playVol - S.windLastSentVol) > SOUND_VOL_DELTA
		or math_abs(pitch - S.windLastSentPitch) > SOUND_PITCH_DELTA then
		S.windSoundPatch:ChangeVolume(playVol, SOUND_UPDATE_INTERVAL)
		S.windSoundPatch:ChangePitch(pitch, SOUND_UPDATE_INTERVAL)
		S.windLastUpdate = now
		S.windLastSentVol = playVol
		S.windLastSentPitch = pitch
	end
end

local function packCameraFilter(ply, activeWep, heldEnt)
	local count = 1
	CAM_FILTER[1] = ply

	if IsValid(activeWep) then
		count = count + 1
		CAM_FILTER[count] = activeWep
	end

	if IsValid(heldEnt) then
		count = count + 1
		CAM_FILTER[count] = heldEnt
	end

	for i = count + 1, 3 do
		CAM_FILTER[i] = nil
	end
end

hook.Add("CalcView", "IC2_CalcView", function(ply, origin, angles, fov)
	if S.inWeaponCalcView or ply ~= LocalPlayer() or not IsValid(ply) then return end

	if not ply:Alive() then
		S.camWeight = 0
		S.lastCalcFrame = -10
		S.drawBody = false
		S.hideVM = false
		restoreHeadPass(false)
		stopAllSounds()
		resetDynamicState(angles, 0)
		return
	end

	local dt = math_Clamp(FrameTime(), 0.0001, 0.05)
	local now = CurTime()
	local canImmerse, isAiming, aimProgress = getImmerseState(ply)

	-- Phase-lock camera weight 1:1 to continuous weapon ADS progress (ARC9/ArcCW/TFA/MW Base)
	-- so camera origin, FOV zoom, and WM<->VM handoff move on the exact same curve with zero lag.
	if aimProgress ~= nil and (isAiming or aimProgress > 0.001) then
		S.camWeight = math_Clamp(1 - aimProgress, 0, 1)
		S.lastAimProgress = aimProgress
		S.hasContinuousADS = true
	else
		-- A latched body block pulls the weight target to zero at the slow
		-- fade rate so the blend settles over frames instead of one cut.
		local target = canImmerse and not S.camBlocked and 1 or 0
		local rate = isAiming and math_max(CFG.transition * 2.5, 10) or CFG.transition
		if S.camBlocked or S.blockFade then
			rate = math_min(rate, CAM_BLOCK_FADE_RATE)
		end
		S.camWeight = math_Approach(S.camWeight, target, dt * rate)
		if S.camWeight == target and not S.camBlocked then
			S.blockFade = false
		end
		S.lastAimProgress = 1 - S.camWeight
		S.hasContinuousADS = false
	end

	updateModelCache(ply)

	if not canImmerse and S.camWeight < 0.002 then
		S.camWeight = 0
		S.lastCalcFrame = -10
		S.drawBody = false
		S.hideVM = false
		S.inADSHandoff = false
		restoreHeadPass(false)
		stopAllSounds()
		resetDynamicState(angles, ply:Health())
		return
	end

	S.lastCalcFrame = FrameNumber()

	-- Mutually exclusive 3D body vs 1st-person viewmodel during ADS:
	-- When entering/exiting ADS, hand off cleanly to the 1st-person viewmodel so 3D arms and VM never overlap.
	local inADSHandoff = isAiming or (aimProgress ~= nil and aimProgress > ADS_VM_HANDOFF_THRESHOLD)
	S.inADSHandoff = inADSHandoff
	if CFG.hide_viewmodel then
		if inADSHandoff then
			S.drawBody = false
			S.hideVM = false
		else
			S.drawBody = S.camWeight > 0.05
			S.hideVM = S.drawBody
		end
	else
		S.drawBody = S.camWeight > 0.05
		S.hideVM = false
	end

	-- Compose with active weapon's CalcView (ARC9/TFA/ArcCW/MW Base ADS FOV zoom, sight alignment, recoil)
	-- so handing off to/from GM:CalcView produces zero FOV, angle, or origin snap.
	local activeWep = ply:GetActiveWeapon()
	local baseOrigin = origin
	local baseAngles = angles
	local baseFov = fov
	if IsValid(activeWep) and activeWep.CalcView and not activeWep.IsIC2Hands then
		S.inWeaponCalcView = true
		local ok, wOrigin, wAngles, wFov = pcall(activeWep.CalcView, activeWep, ply, Vector(origin), Angle(angles), fov)
		S.inWeaponCalcView = false
		if ok then
			if wOrigin then baseOrigin = wOrigin end
			if wAngles then baseAngles = wAngles end
			if wFov then baseFov = wFov end
		end
	end

	local baseEyePos = ply:EyePos()
	local baseEyeAng = ply:EyeAngles()
	local punchAng = ply:GetViewPunchAngles()

	-- Preserve engine/weapon screen-shake & weapon CalcView angle delta without double-applying ViewPunchAngles
	local shakeAngP = math_Clamp(math_AngleDifference(baseAngles.p, baseEyeAng.p + punchAng.p), -15, 15)
	local shakeAngY = math_Clamp(math_AngleDifference(baseAngles.y, baseEyeAng.y + punchAng.y), -15, 15)
	local shakeAngR = math_Clamp(math_AngleDifference(baseAngles.r, baseEyeAng.r + punchAng.r), -15, 15)

	-- Smooth ONLY the relative head-bone offset from baseEyePos and the head-bone angle delta:
	-- keeps mouse aiming and movement 1:1 responsive so 3D TPIK arms never lag/fly away while walking & shooting.
	local rawOffX, rawOffY, rawOffZ = 0, 0, 0
	local headDeltaP, headDeltaY, headDeltaR = 0, 0, 0
	local att = S.eyeAttID and ply:GetAttachment(S.eyeAttID)
	if att and att.Pos and not att.Pos:IsZero() and att.Pos:DistToSqr(baseEyePos) < 3600 then
		rawOffX = math_Clamp(att.Pos.x - baseEyePos.x, -EYE_OFFSET_MAX_XY, EYE_OFFSET_MAX_XY)
		rawOffY = math_Clamp(att.Pos.y - baseEyePos.y, -EYE_OFFSET_MAX_XY, EYE_OFFSET_MAX_XY)
		rawOffZ = math_Clamp(att.Pos.z - baseEyePos.z, -EYE_OFFSET_MAX_Z, EYE_OFFSET_MAX_Z)

		if CFG.realism and att.Ang then
			local dp = math_AngleDifference(att.Ang.p, baseEyeAng.p)
			local dy = math_AngleDifference(att.Ang.y, baseEyeAng.y)
			local dr = math_AngleDifference(att.Ang.r, baseEyeAng.r)

			-- Smooth attenuation for large torso/head divergence instead of a hard 45-deg cliff snap
			local maxDiv = math_max(math_abs(dp), math_abs(dy), math_abs(dr))
			local fade = 1 - math_Clamp((maxDiv - REALISM_FADE_START_DEG) / REALISM_FADE_SPAN_DEG, 0, 1)
			if fade > 0 then
				headDeltaP = math_Clamp(dp, -REALISM_MAX_PITCH, REALISM_MAX_PITCH) * fade
				headDeltaY = math_Clamp(dy, -REALISM_MAX_YAW, REALISM_MAX_YAW) * fade
				headDeltaR = math_Clamp(dr, -REALISM_MAX_ROLL, REALISM_MAX_ROLL) * fade
			end
		end
	end

	if not S.hasEyeOff then
		S.smoothEyeOff.x = rawOffX
		S.smoothEyeOff.y = rawOffY
		S.smoothEyeOff.z = rawOffZ
		S.hasEyeOff = true
	else
		local posAlpha = damp(EYE_OFFSET_SMOOTH_RATE, dt)
		S.smoothEyeOff.x = Lerp(posAlpha, S.smoothEyeOff.x, rawOffX)
		S.smoothEyeOff.y = Lerp(posAlpha, S.smoothEyeOff.y, rawOffY)
		S.smoothEyeOff.z = Lerp(posAlpha, S.smoothEyeOff.z, rawOffZ)
	end

	SCRATCH.eyePos.x = baseEyePos.x + S.smoothEyeOff.x
	SCRATCH.eyePos.y = baseEyePos.y + S.smoothEyeOff.y
	SCRATCH.eyePos.z = baseEyePos.z + S.smoothEyeOff.z

	local angAlpha = damp(CFG.smooth, dt)
	S.smoothHeadP = Lerp(angAlpha, S.smoothHeadP, headDeltaP)
	S.smoothHeadY = Lerp(angAlpha, S.smoothHeadY, headDeltaY)
	S.smoothHeadR = Lerp(angAlpha, S.smoothHeadR, headDeltaR)

	SCRATCH.targetAng.p = baseEyeAng.p + S.smoothHeadP
	SCRATCH.targetAng.y = baseEyeAng.y + S.smoothHeadY
	SCRATCH.targetAng.r = baseEyeAng.r + S.smoothHeadR

	local vel = ply:GetVelocity()
	local speed2D = vel:Length2D()
	local totalSpeed = vel:Length()
	local onGround = ply:OnGround()
	local noclip = ply:GetMoveType() == MOVETYPE_NOCLIP
	local underwater = ply:WaterLevel() >= 3

	-- 1. Turn & Strafe Roll Lean
	local totalLeanRoll = 0
	if CFG.roll_lean then
		local curYaw = baseEyeAng.y
		local yawDelta = math_AngleDifference(curYaw, S.lastEyeYaw)
		local turnRate = yawDelta / dt
		local turnTarget = math_Clamp(-turnRate * 0.012, -3.5, 3.5)
		S.currentTurnRoll = Lerp(damp(12, dt), S.currentTurnRoll, turnTarget)

		local strafeSpeed = vel:Dot(ply:GetRight())
		local strafeTarget = math_Clamp(strafeSpeed * 0.01, -2.8, 2.8)
		S.currentStrafeRoll = Lerp(damp(10, dt), S.currentStrafeRoll, strafeTarget)

		totalLeanRoll = S.currentTurnRoll + S.currentStrafeRoll
	else
		S.currentTurnRoll = 0
		S.currentStrafeRoll = 0
	end
	S.lastEyeYaw = baseEyeAng.y

	-- 2. Landing Shock Dip
	if CFG.landing_dip and not noclip and not underwater then
		if onGround and not S.wasOnGround and S.lastVelZ < -160 then
			local impact = math_Clamp(-S.lastVelZ, 160, 850)
			S.landingDipTarget = math_Clamp((impact - 120) / 130, 0.4, 5.0)
		end
		S.landingDipTarget = math_Approach(S.landingDipTarget, 0, dt * 16)
		S.landingDip = Lerp(damp(18, dt), S.landingDip, S.landingDipTarget)
	else
		S.landingDipTarget = 0
		S.landingDip = 0
	end
	S.wasOnGround = onGround
	S.lastVelZ = vel.z

	-- 3. Organic Breathing Sway
	local breathPitch, breathRoll, breathZ = 0, 0, 0
	if CFG.breathing then
		local targetBreathScale = speed2D > 30 and 0.25 or 1.0
		if ply:Crouching() then
			targetBreathScale = targetBreathScale * 0.55
		end
		S.breathScale = Lerp(damp(5, dt), S.breathScale, targetBreathScale)
		S.breathPhase = (S.breathPhase + dt * 1.75) % (math_pi * 200)

		breathPitch = math_sin(S.breathPhase) * 0.22 * S.breathScale
		breathRoll = math_cos(S.breathPhase * 0.85) * 0.14 * S.breathScale
		breathZ = math_sin(S.breathPhase) * 0.16 * S.breathScale
	end

	-- 4. Longitudinal G-Force Neck Inertia
	if CFG.gforce and not noclip then
		if not S.hasVelSample then
			S.smoothVel:Set(vel)
			S.lastSmoothVel:Set(vel)
			S.hasVelSample = true
		else
			local vAlpha = damp(14, dt)
			S.smoothVel.x = Lerp(vAlpha, S.smoothVel.x, vel.x)
			S.smoothVel.y = Lerp(vAlpha, S.smoothVel.y, vel.y)
			S.smoothVel.z = Lerp(vAlpha, S.smoothVel.z, vel.z)
		end

		SCRATCH.accel.x = (S.smoothVel.x - S.lastSmoothVel.x) / dt
		SCRATCH.accel.y = (S.smoothVel.y - S.lastSmoothVel.y) / dt
		SCRATCH.accel.z = 0
		S.lastSmoothVel:Set(S.smoothVel)

		local fwdAccel = SCRATCH.accel:Dot(ply:GetForward())
		local gTarget = math_Clamp(-fwdAccel * 0.0028, -2.2, 2.2)
		S.currentGforcePitch = Lerp(damp(8, dt), S.currentGforcePitch, gTarget)
	else
		S.currentGforcePitch = 0
		S.hasVelSample = false
	end

	-- 5. Cadence Footstep Bob
	local bobYaw, bobZ = 0, 0
	if CFG.footstep_bob then
		local movingOnGround = onGround and not noclip and speed2D > 20
		local targetBobWeight = movingOnGround and math_Clamp(speed2D / 250, 0, 1) or 0
		S.bobWeight = Lerp(damp(10, dt), S.bobWeight, targetBobWeight)

		if S.bobWeight > 0.005 then
			local stepRate = math_Clamp(speed2D * 0.032, 4.5, 12.5)
			S.footstepPhase = (S.footstepPhase + dt * stepRate) % (math_pi * 200)
			bobYaw = math_sin(S.footstepPhase) * 0.35 * S.bobWeight
			bobZ = math_abs(math_cos(S.footstepPhase)) * 0.45 * S.bobWeight
		end
	else
		S.bobWeight = 0
	end

	-- 6. Dynamic Sprint / Fall FOV
	if CFG.speed_fov then
		local fovTarget = totalSpeed > 220 and math_Clamp((totalSpeed - 220) / 38, 0, 5.5) or 0
		S.currentSpeedFOV = Lerp(damp(6, dt), S.currentSpeedFOV, fovTarget)
	else
		S.currentSpeedFOV = 0
	end

	-- 7. Directional Damage Flinch (client HP-delta fallback suppressed after net flinch)
	local curHealth = ply:Health()
	if CFG.flinch then
		if curHealth < S.lastHealth
			and S.lastHealth > 0
			and (now - S.lastNetFlinchTime) > FLINCH_FALLBACK_SUPPRESS then
			triggerFlinch(S.lastHealth - curHealth, 0, 0)
		end
		S.flinchIntensity = Lerp(damp(10, dt), S.flinchIntensity, 0)
		if S.flinchIntensity < 0.005 then
			S.flinchIntensity = 0
		end
	else
		S.flinchIntensity = 0
	end
	S.lastHealth = curHealth

	-- 8. Organic Micro Eye Saccades (idle only)
	if CFG.saccades and speed2D < 35 and onGround then
		if now > S.nextSaccade then
			S.nextSaccade = now + math_random(12, 26) * 0.1
			S.targetSaccadePitch = (math_random() - 0.5) * 0.35
			S.targetSaccadeYaw = (math_random() - 0.5) * 0.5
		end
		local sAlpha = damp(10, dt)
		S.saccadePitch = Lerp(sAlpha, S.saccadePitch, S.targetSaccadePitch)
		S.saccadeYaw = Lerp(sAlpha, S.saccadeYaw, S.targetSaccadeYaw)
	else
		local sAlpha = damp(8, dt)
		S.saccadePitch = Lerp(sAlpha, S.saccadePitch, 0)
		S.saccadeYaw = Lerp(sAlpha, S.saccadeYaw, 0)
	end

	-- 9 & 10. Heartbeat Pulse & Wind Rush Audio
	local heartPulseFOV = updateHeartbeatAudio(ply, now, dt, CFG.heartbeat and curHealth > 0 and curHealth <= 25, curHealth)
	updateWindAudio(ply, now, dt, totalSpeed, underwater, noclip)

	-- Preserve ScreenShake / weapon CalcView origin offset (clamped to 12 units max to block teleport exploits)
	SCRATCH.shakePos.x = baseOrigin.x - baseEyePos.x
	SCRATCH.shakePos.y = baseOrigin.y - baseEyePos.y
	SCRATCH.shakePos.z = baseOrigin.z - baseEyePos.z
	if SCRATCH.shakePos:LengthSqr() > MAX_SHAKE_DIST_SQR then
		SCRATCH.shakePos:Normalize()
		SCRATCH.shakePos:Mul(MAX_SHAKE_DIST)
	end

	-- Target camera position with offsets, ScreenShake, and vertical dynamics before anti-clip trace
	local fwd = SCRATCH.targetAng:Forward()
	local rgt = SCRATCH.targetAng:Right()
	local up = SCRATCH.targetAng:Up()

	local ox, oy, oz = CFG.offset_x, CFG.offset_y, CFG.offset_z
	local dynZ = (-S.landingDip + breathZ - bobZ) * S.camWeight

	SCRATCH.camPos.x = SCRATCH.eyePos.x + SCRATCH.shakePos.x + fwd.x * (ox + 2) + rgt.x * oy + up.x * oz
	SCRATCH.camPos.y = SCRATCH.eyePos.y + SCRATCH.shakePos.y + fwd.y * (ox + 2) + rgt.y * oy + up.y * oz
	SCRATCH.camPos.z = SCRATCH.eyePos.z + SCRATCH.shakePos.z + fwd.z * (ox + 2) + rgt.z * oy + up.z * oz + dynZ

	local blend = smoothStep(S.camWeight)

	local hitPos = SCRATCH.camPos
	if not noclip and (blend ~= 0 or S.camBlocked) then
		local heldEnt = IsValid(activeWep) and activeWep.GetCarrying and activeWep:GetCarrying() or nil
		packCameraFilter(ply, activeWep, heldEnt)

		TRACE_CAM.start:Set(baseEyePos)
		TRACE_CAM.endpos:Set(SCRATCH.camPos)

		util_TraceHull(TRACE_CAM)

		CAM_FILTER[1] = nil
		CAM_FILTER[2] = nil
		CAM_FILTER[3] = nil

		if CAM_TRACE_OUT.StartSolid then
			hitPos = baseEyePos
			S.camBlocked = true
			S.blockFade = true
		elseif CAM_TRACE_OUT.Hit then
			hitPos = CAM_TRACE_OUT.HitPos

			-- The player is filtered out of the trace, so a wall hit can pull
			-- the target inside the expanded body volume. Latch the block so
			-- the weight target above eases the camera out over several
			-- frames instead of rendering from inside the body.
			local feetPos = ply:GetPos()
			local relX = hitPos.x - feetPos.x
			local relY = hitPos.y - feetPos.y
			local relZ = hitPos.z - feetPos.z
			local obbMins = ply:OBBMins()
			local obbMaxs = ply:OBBMaxs()
			if relX > obbMins.x - HULL_SIZE and relX < obbMaxs.x + HULL_SIZE
				and relY > obbMins.y - HULL_SIZE and relY < obbMaxs.y + HULL_SIZE
				and relZ > obbMins.z - HULL_SIZE and relZ < obbMaxs.z + HULL_SIZE then
				S.camBlocked = true
				S.blockFade = true
			else
				S.camBlocked = false
			end
		else
			S.camBlocked = false
		end
	end

	-- Symmetric SmoothStep blend between weapon's CalcView (blend=0) and immersive camera (blend=1)
	lerpVectorInPlace(VIEW_DATA.origin, blend, baseOrigin, hitPos)

	SCRATCH.desiredAng.p = SCRATCH.targetAng.p + punchAng.p + shakeAngP
	SCRATCH.desiredAng.y = SCRATCH.targetAng.y + punchAng.y + shakeAngY
	SCRATCH.desiredAng.r = SCRATCH.targetAng.r + punchAng.r + shakeAngR
	lerpAngleInPlace(VIEW_DATA.angles, blend, baseAngles, SCRATCH.desiredAng)

	local flinchAmt = S.flinchIntensity
	VIEW_DATA.angles.p = VIEW_DATA.angles.p
		+ (breathPitch + S.currentGforcePitch + S.flinchPitch * flinchAmt + S.saccadePitch) * blend
	VIEW_DATA.angles.y = VIEW_DATA.angles.y
		+ (bobYaw + S.flinchYaw * flinchAmt + S.saccadeYaw) * blend
	VIEW_DATA.angles.r = VIEW_DATA.angles.r
		+ (totalLeanRoll + breathRoll + S.flinchRoll * flinchAmt) * blend
	VIEW_DATA.angles:Normalize()
	VIEW_DATA.angles.p = math_Clamp(VIEW_DATA.angles.p, -89, 89)

	-- Blend FOV scale smoothly (1.0 in ADS -> CFG.fov_scale immersed) while keeping weapon ADS zoom intact
	local effFovScale = Lerp(blend, 1.0, CFG.fov_scale)
	VIEW_DATA.fov = math_Clamp((baseFov + (S.currentSpeedFOV + heartPulseFOV) * blend) * effFovScale, 15, 130)
	VIEW_DATA.znear = Lerp(blend, 3.0, CFG.znear)
	VIEW_DATA.drawviewer = S.drawBody

	return VIEW_DATA
end)

hook.Add("PrePlayerDraw", "IC2_HideHeadPre", function(ply, flags)
	if ply ~= LocalPlayer() or S.isHeadHiddenThisPass then return end
	if not isActiveThisFrame() or not S.drawBody or not CFG.hide_head then return end
	if not S.headBone or S.headBone < 0 then return end
	if bit_band(flags or 0, STUDIO_SHADOW_FLAG) ~= 0 then return end
	if render_GetRenderTarget() ~= nil then return end
	if S.headBone >= ply:GetBoneCount() then return end

	S.savedHeadScale:Set(ply:GetManipulateBoneScale(S.headBone))
	S.isHeadHiddenThisPass = true
	S.hiddenHeadPly = ply
	S.hiddenHeadBone = S.headBone
	S.hiddenHeadModel = ply:GetModel()

	-- Set ManipulateBoneScale (for any SetupBones run AFTER us, e.g., ARC9_TPIK) AND collapse ONLY
	-- the head bone subtree via SetBoneMatrix WITHOUT calling InvalidateBoneCache/SetupBones
	-- (preserves ARC9_TPIK / PAC3 / IK arm & hand bone matrices already solved in PrePlayerDraw!).
	ply:ManipulateBoneScale(S.headBone, VEC_HIDE)
	collapseHeadSubtree(ply)
end)

hook.Add("ARC9_TPIK_PostSolve", "IC2_HideHeadAfterTPIK", function(_, ply)
	if S.isHeadHiddenThisPass and ply == S.hiddenHeadPly then
		collapseHeadSubtree(ply)
	end
end)

local function captureMirroredWorldModelPose(ply)
	local wep = ply:GetActiveWeapon()
	if not IsValid(wep) or not wep.ARC9 or not wep.MirrorVMWM or not wep.GetWM then
		S.wmValid = false
		S.wmRefWep = nil
		return
	end

	local wm = wep:GetWM()
	local vm = ply:GetViewModel()
	if not IsValid(wm) or not IsValid(vm) then return end

	local wmModel = wm:GetModel()
	if not wmModel or wmModel == "" or wmModel ~= vm:GetModel() then
		S.wmValid = false
		return
	end

	local wmPos = wm:GetPos()
	if wmPos:IsZero() then return end

	local wmAng = wm:GetAngles()
	local camPos = VIEW_DATA.origin
	local camAng = VIEW_DATA.angles

	local lPos, lAng = WorldToLocal(wmPos, wmAng, camPos, camAng)
	if lPos:LengthSqr() > 2500 then return end

	local wmCenter = wm:WorldSpaceCenter()
	local cPos = WorldToLocal(wmCenter, wmAng, camPos, camAng)
	if cPos.x <= 1 or cPos.x > 65 then return end

	S.wmLocalPos:Set(lPos)
	S.wmLocalCenter:Set(cPos)
	S.wmLocalAng:Set(lAng)
	S.wmRefWorldFov = VIEW_DATA.fov
	S.wmScale = math_Clamp(wm:GetModelScale() or 1, 0.5, 2.0)
	S.wmRefWep = wep
	S.wmRefModel = wmModel
	S.wmValid = true
end

hook.Add("PostPlayerDraw", "IC2_HideHeadPost", function(ply, flags)
	if S.isHeadHiddenThisPass and ply == S.hiddenHeadPly then
		restoreHeadPass(true)
	end

	if ply == LocalPlayer()
		and isActiveThisFrame()
		and S.drawBody
		and CFG.hide_viewmodel
		and not S.inADSHandoff
		and render_GetRenderTarget() == nil
		and bit_band(flags or 0, STUDIO_SHADOW_FLAG) == 0
		and bit_band(flags or 0, STUDIO_SSAO_FLAG) == 0 then
		captureMirroredWorldModelPose(ply)
	end
end)

-- Seamlessly match 1st-person ViewModel start/end pose to the captured 3D TPIK WorldModel pose
-- during ADS enter/exit (with exact perspective FOV & scale compensation) so there is zero pop/teleport.
hook.Add("CalcViewModelView", "IC2_SmoothADSVMHandoff", function(wep, vm, oldEyePos, oldEyeAng, eyePos, eyeAng)
	if not IsValid(wep) or not IsValid(vm) then return end
	if not isActiveThisFrame() or not CFG.hide_viewmodel or S.hideVM or not S.inADSHandoff then return end
	if not S.wmValid or S.wmRefWep ~= wep or S.wmRefModel ~= vm:GetModel() then return end

	local progress = math_Clamp(S.lastAimProgress, 0, 1)
	if progress >= ADS_VM_MATCH_END then return end

	local matchWeight = 1 - smoothStep(progress / ADS_VM_MATCH_END)
	if matchWeight <= 0.001 then return end

	-- Run the weapon's standard GetViewModelPosition / CalcViewModelView (mirroring GM:CalcViewModelView)
	local vmOrigin, vmAngles = eyePos, eyeAng
	local getVMPos = wep.GetViewModelPosition
	if getVMPos then
		local p, a = getVMPos(wep, eyePos * 1, eyeAng * 1)
		if p then vmOrigin = p end
		if a then vmAngles = a end
	end

	local calcVM = wep.CalcViewModelView
	if calcVM then
		local p, a = calcVM(wep, vm, oldEyePos * 1, oldEyeAng * 1, eyePos * 1, eyeAng * 1)
		if p then vmOrigin = p end
		if a then vmAngles = a end
	end

	-- Read ARC9's cached SmoothedViewModelFOV without calling GetViewModelFOV() (avoids advancing its FrameTime approach twice)
	local vmFov = wep.SmoothedViewModelFOV or wep.ViewModelFOV or 62
	vmFov = math_Clamp(vmFov, 20, 120)
	local worldFov = math_Clamp(S.wmRefWorldFov or 90, 20, 130)

	local tanW = math_tan(worldFov * DEG2RAD_HALF)
	local tanVM = math_tan(vmFov * DEG2RAD_HALF)
	if tanVM <= 0.001 then return vmOrigin, vmAngles end

	local invScale = 1 / S.wmScale
	local fovRatio = math_Clamp(tanW / tanVM, 0.5, 2.5)
	local lPos = S.wmLocalPos
	local cPos = S.wmLocalCenter

	S.vmMatchLocalPos.x = (cPos.x * fovRatio - (cPos.x - lPos.x)) * invScale
	S.vmMatchLocalPos.y = lPos.y * invScale
	S.vmMatchLocalPos.z = lPos.z * invScale

	local wmMatchPos, wmMatchAng = LocalToWorld(S.vmMatchLocalPos, S.wmLocalAng, eyePos, eyeAng)

	-- Sanity guard against extreme distances on malformed models
	if wmMatchPos:DistToSqr(vmOrigin) > 2500 then
		return vmOrigin, vmAngles
	end

	lerpVectorInPlace(S.vmBlendPos, matchWeight, vmOrigin, wmMatchPos)
	lerpAngleInPlace(S.vmBlendAng, matchWeight, vmAngles, wmMatchAng)

	return S.vmBlendPos, S.vmBlendAng
end)

hook.Add("PostDrawOpaqueRenderables", "IC2_HideHeadSafety3D", function()
	if S.isHeadHiddenThisPass then
		restoreHeadPass(true)
	end
end)

hook.Add("PostDrawTranslucentRenderables", "IC2_HideHeadSafetyTranslucent", function()
	if S.isHeadHiddenThisPass then
		restoreHeadPass(true)
	end
end)

hook.Add("PostRender", "IC2_HideHeadSafetyFrame", function()
	if S.isHeadHiddenThisPass then
		restoreHeadPass(false)
	end
end)

hook.Add("PreDrawViewModel", "IC2_HideViewModel", function(vm, ply, wep)
	if ply == LocalPlayer() and shouldHideViewModel(ply, wep) then
		return true
	end
end)

hook.Add("PreDrawPlayerHands", "IC2_HidePlayerHands", function(hands, vm, ply, wep)
	if ply == LocalPlayer() and shouldHideViewModel(ply, wep) then
		return true
	end
end)
