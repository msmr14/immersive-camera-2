local I = IC2._I
local NET = I.NET
local CFG = I.CFG
local SV_CVARS = I.SV_CVARS
local isFiniteNumber = I.IsFiniteNumber
local getImmerseState = I.GetImmerseState
local shouldHideViewModel = I.ShouldHideViewModel
local isVManipActive = I.IsVManipActive

local LocalPlayer = LocalPlayer
local IsValid = IsValid
local FrameTime = FrameTime
local FrameNumber = FrameNumber
local CurTime = CurTime
local Lerp = Lerp
local CreateSound = CreateSound
local Vector = Vector
local Angle = Angle
local Matrix = Matrix
local ErrorNoHalt = ErrorNoHalt

local isvector = isvector
local isangle = isangle
local isfunction = isfunction
local pcall = pcall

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
local SOUND_RETRY_COOLDOWN = 0.5

local WIND_START_SPEED = 350
local WIND_STOP_SPEED = 320
local WIND_SPEED_SPAN = 420
local WIND_MAX_VOL = 0.45
local WIND_BASE_PITCH = 90
local WIND_PITCH_SCALE = 0.04
local WIND_MAX_PITCH_ADD = 35

local CRIT_HP = I.CRITICAL_HEALTH_THRESHOLD
local FLINCH_FALLBACK_SUPPRESS = 0.65
local WATCHDOG_STALE_FRAMES = 8

local RAW_DT_MIN = 0.001
local RAW_DT_DERIV_MAX = 0.04
local SIM_DT_MAX = 0.05
local MAX_TELEPORT_DIST_SQR = 10000
local MAX_SHAKE_DIST = 12
local MAX_SHAKE_DIST_SQR = MAX_SHAKE_DIST * MAX_SHAKE_DIST
local MAX_SHAKE_ANG = 15

local EYE_BASE_FORWARD = 2.0
local LOOK_DOWN_MIN_FWD = 7.5
local LOOK_DOWN_START_PITCH = 15
local LOOK_DOWN_SPAN_PITCH = 70
local LOOK_DOWN_MIN_OFF_Z = -4
local EYE_OFFSET_MAX_XY = 14
local EYE_OFFSET_MAX_Z = 10
local EYE_OFFSET_MAX_DIST_SQR = 3600
local EYE_ATT_RETRY_INTERVAL = 0.5

local REALISM_FADE_START_DEG = 28
local REALISM_FADE_SPAN_DEG = 22
local REALISM_MAX_PITCH = 3.5
local REALISM_MAX_YAW = 3.5
local REALISM_MAX_ROLL = 4.0
local ROLL_HIGHPASS_RATE = 2.0
local MAX_PROC_PITCH = 6.0
local MAX_PROC_ROLL = 6.0

local ADS_VM_HANDOFF_THRESHOLD = 0.03
local ADS_VM_MATCH_END = 0.85
local WM_MAX_LOCAL_DIST_SQR = 2500
local WM_MAX_FORWARD_DIST = 65
local WM_MIN_SCALE = 0.5
local WM_MAX_SCALE = 2.0
local DEFAULT_VM_FOV = 62

local LANDING_MIN_VEL_Z = -160
local LANDING_MAX_VEL_Z = 850
local BOB_MIN_SPEED = 20
local BOB_FULL_SPEED = 250
local SPEED_FOV_START = 220
local SPEED_FOV_SPAN = 38
local SPEED_FOV_MAX = 5.5
local SACCADE_MAX_SPEED = 35

-- Non-zero scale preserves an invertible bone matrix (avoids NaN shadow/render artifacts)
local VEC_HIDE = Vector(0.001, 0.001, 0.001)
local HULL_SIZE = 3.5
local HULL_MINS = Vector(-HULL_SIZE, -HULL_SIZE, -HULL_SIZE)
local HULL_MAXS = Vector(HULL_SIZE, HULL_SIZE, HULL_SIZE)
local CAM_BLOCK_FADE_RATE = 6
local BLOCK_ENTER_RADIUS_SQR = 11 * 11
local BLOCK_EXIT_RADIUS_SQR = 17 * 17
local BLOCK_HOLD_TIME = 0.12

local HEAD_BONE_CANDIDATES = {
	"ValveBiped.Bip01_Head1",
	"ValveBiped.Bip01_Head",
	"bip_head",
	"Bip01_Head1",
	"Bip01_Head",
	"Head",
	"head",
}

local HEAD_EXCLUDE_WORDS = {
	"gear",
	"strap",
	"helm",
	"lamp",
	"headset",
	"forehead",
	"backhead",
	"bulkhead",
	"arrowhead",
}

local LIMB_PROTECT_WORDS = {
	"hand",
	"arm",
	"clavicle",
	"spine",
	"pelvis",
	"thigh",
	"calf",
	"foot",
	"finger",
	"wrist",
	"shoulder",
	"elbow",
	"forearm",
}

local EYE_ATT_CANDIDATES = {
	"eyes",
	"eyes_attachment",
	"head",
}

local S = {
	camWeight = 0,
	camBlocked = false,
	blockPinched = false,
	blockFade = false,
	blockReleaseAt = 0,
	lastCalcFrame = -10,
	lastSimFrame = -10,
	drawBody = false,
	hideVM = false,
	inWeaponCalcView = false,
	inADSHandoff = false,
	lastAimProgress = 0,
	hasEyeOff = false,
	hasLastEyeYaw = false,
	smoothEyeOff = Vector(0, 0, 0),
	smoothHeadP = 0,
	smoothHeadY = 0,
	smoothHeadR = 0,
	headRollBase = 0,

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
	lastBoneCount = 0,
	nextAttRetry = 0,
	headBone = nil,
	headSubtree = {},
	eyeAttID = nil,

	isHeadHiddenThisPass = false,
	hiddenHeadPly = nil,
	hiddenHeadModel = "",
	savedHeadCount = 0,
	savedHeadBones = {},
	savedHeadMats = {},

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
	lastPlyPos = Vector(0, 0, 0),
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
	heartAudio = {
		patch = nil,
		vol = 0,
		lastUpdate = 0,
		lastSentVol = -1,
		lastSentPitch = -1,
		retryAt = 0,
	},
	windAudio = {
		patch = nil,
		vol = 0,
		lastUpdate = 0,
		lastSentVol = -1,
		lastSentPitch = -1,
		retryAt = 0,
	},
}

I.S = S

local loggedWepErrors = {}

local SCRATCH = {
	eyePos = Vector(0, 0, 0),
	camPos = Vector(0, 0, 0),
	shakePos = Vector(0, 0, 0),
	accel = Vector(0, 0, 0),
	targetAng = Angle(0, 0, 0),
	desiredAng = Angle(0, 0, 0),
	yawAng = Angle(0, 0, 0),
	wepOrigin = Vector(0, 0, 0),
	wepAngles = Angle(0, 0, 0),
	vmOldPos = Vector(0, 0, 0),
	vmOldAng = Angle(0, 0, 0),
	vmEyePos = Vector(0, 0, 0),
	vmEyeAng = Angle(0, 0, 0),
	vmResPos = Vector(0, 0, 0),
	vmResAng = Angle(0, 0, 0),
}

local function isFiniteVector(v)
	return isvector(v) and isFiniteNumber(v.x) and isFiniteNumber(v.y) and isFiniteNumber(v.z)
end

local function isFiniteAngle(a)
	return isangle(a) and isFiniteNumber(a.p) and isFiniteNumber(a.y) and isFiniteNumber(a.r)
end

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

local function stopAudioState(audio)
	if audio.patch then
		audio.patch:Stop()
		audio.patch = nil
	end
	audio.vol = 0
	audio.lastUpdate = 0
	audio.lastSentVol = -1
	audio.lastSentPitch = -1
	audio.retryAt = 0
end

local function stopAllSounds()
	stopAudioState(S.windAudio)
	stopAudioState(S.heartAudio)
end

local function updateLoopSound(audio, ply, soundPath, now, targetVol, pitch)
	if targetVol <= 0.01 then
		if audio.patch then
			stopAudioState(audio)
		end
		return
	end

	if not audio.patch or not audio.patch:IsPlaying() then
		if audio.patch then
			audio.patch:Stop()
			audio.patch = nil
		end
		if now < audio.retryAt then return end
		audio.retryAt = now + SOUND_RETRY_COOLDOWN

		local patch = CreateSound(ply, soundPath)
		if patch then
			patch:SetSoundLevel(0)
			patch:PlayEx(targetVol, pitch)
			audio.patch = patch
			audio.lastUpdate = now
			audio.lastSentVol = targetVol
			audio.lastSentPitch = pitch
		end
		return
	end

	local needUpdate = (now - audio.lastUpdate) >= SOUND_UPDATE_INTERVAL
		and (math_abs(targetVol - audio.lastSentVol) > SOUND_VOL_DELTA
			or math_abs(pitch - audio.lastSentPitch) > SOUND_PITCH_DELTA)

	if not needUpdate then return end

	audio.patch:ChangeVolume(targetVol, SOUND_UPDATE_INTERVAL)
	audio.patch:ChangePitch(pitch, SOUND_UPDATE_INTERVAL)
	audio.lastUpdate = now
	audio.lastSentVol = targetVol
	audio.lastSentPitch = pitch
end

local function restoreHeadPass(invalidateCache)
	if not S.isHeadHiddenThisPass then return end
	S.isHeadHiddenThisPass = false

	local ply = S.hiddenHeadPly
	if IsValid(ply) and ply:GetModel() == S.hiddenHeadModel then
		local boneCount = ply:GetBoneCount()
		for i = 1, S.savedHeadCount do
			local bone = S.savedHeadBones[i]
			local mat = S.savedHeadMats[i]
			if bone and mat and bone < boneCount then
				ply:SetBoneMatrix(bone, mat)
			end
		end
		if invalidateCache then
			ply:InvalidateBoneCache()
		end
	end

	S.savedHeadCount = 0
	S.hiddenHeadPly = nil
	S.hiddenHeadModel = ""
end

local function isBoneAlreadySaved(bone)
	for i = 1, S.savedHeadCount do
		if S.savedHeadBones[i] == bone then
			return true
		end
	end

	return false
end

local function collapseHeadSubtree(ply, saveMatrices)
	local subtree = S.headSubtree
	local count = #subtree
	if count == 0 then return end

	local boneCount = ply:GetBoneCount()
	local headBone = subtree[1]
	if not headBone or headBone < 0 or headBone >= boneCount then return end

	local headMat = ply:GetBoneMatrix(headBone)
	if not headMat then return end

	local headPos = headMat:GetTranslation()
	local savedCount = saveMatrices and 0 or S.savedHeadCount

	for i = 1, count do
		local bone = subtree[i]
		if bone and bone >= 0 and bone < boneCount then
			local mat = i == 1 and headMat or ply:GetBoneMatrix(bone)
			if mat then
				if saveMatrices or not isBoneAlreadySaved(bone) then
					savedCount = savedCount + 1
					local slot = S.savedHeadMats[savedCount]
					if not slot then
						slot = Matrix()
						S.savedHeadMats[savedCount] = slot
					end
					slot:Set(mat)
					S.savedHeadBones[savedCount] = bone
				end

				mat:SetScale(VEC_HIDE)
				if i > 1 then
					mat:SetTranslation(headPos)
				end
				ply:SetBoneMatrix(bone, mat)
			end
		end
	end

	S.savedHeadCount = savedCount
end

local function resetWeaponPoseCache()
	S.wmValid = false
	S.wmRefWep = nil
	S.wmRefModel = ""
end

local function resetDynamicState(angles, health)
	if angles then
		S.lastEyeYaw = angles.y
		S.hasLastEyeYaw = true
	else
		S.hasLastEyeYaw = false
	end

	S.drawBody = false
	S.hideVM = false
	S.camBlocked = false
	S.blockPinched = false
	S.blockFade = false
	S.blockReleaseAt = 0
	S.inADSHandoff = false
	S.lastAimProgress = 0
	S.hasEyeOff = false
	S.smoothEyeOff:Zero()
	S.smoothHeadP = 0
	S.smoothHeadY = 0
	S.smoothHeadR = 0
	S.headRollBase = 0

	resetWeaponPoseCache()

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

local function nameContainsAny(lowerName, words)
	for i = 1, #words do
		if string_find(lowerName, words[i], 1, true) then
			return true
		end
	end

	return false
end

local function findEyeAttachment(ply)
	for i = 1, #EYE_ATT_CANDIDATES do
		local att = ply:LookupAttachment(EYE_ATT_CANDIDATES[i])
		if att and att > 0 then
			return att
		end
	end

	return nil
end

local function findHeadBone(ply, boneCount)
	for i = 1, #HEAD_BONE_CANDIDATES do
		local id = ply:LookupBone(HEAD_BONE_CANDIDATES[i])
		if id and id >= 0 and id < boneCount then
			local bname = ply:GetBoneName(id)
			if bname and bname ~= "__INVALIDBONE__" then
				return id
			end
		end
	end

	for i = 0, boneCount - 1 do
		local name = ply:GetBoneName(i)
		if name and name ~= "__INVALIDBONE__" then
			local lname = string_lower(name)
			if string_find(lname, "head", 1, true) and not nameContainsAny(lname, HEAD_EXCLUDE_WORDS) then
				return i
			end
		end
	end

	return nil
end

local function buildHeadSubtree(ply, headBone)
	local subtree = S.headSubtree
	local seen = {[headBone] = true}
	subtree[1] = headBone
	local readIdx = 1
	local writeIdx = 1

	while readIdx <= writeIdx do
		local parent = subtree[readIdx]
		readIdx = readIdx + 1
		local children = ply:GetChildBones(parent)
		if not children then continue end

		for i = 1, #children do
			local child = children[i]
			if child and child >= 0 and not seen[child] then
				local cname = ply:GetBoneName(child)
				local validName = cname and cname ~= "__INVALIDBONE__"
				local protected = not validName or nameContainsAny(string_lower(cname), LIMB_PROTECT_WORDS)
				if not protected then
					seen[child] = true
					writeIdx = writeIdx + 1
					subtree[writeIdx] = child
				end
			end
		end
	end
end

local function updateModelCache(ply, now)
	local mdl = ply:GetModel()
	local boneCount = ply:GetBoneCount()
	if not mdl or mdl == "" or mdl == "models/error.mdl" or boneCount <= 0 then
		if S.lastModel ~= "" then
			restoreHeadPass(true)
			S.lastModel = ""
			S.lastBoneCount = 0
			S.headBone = nil
			S.headSubtree = {}
			S.eyeAttID = nil
		end
		return nil
	end

	if mdl == S.lastModel and boneCount == S.lastBoneCount then
		if not S.eyeAttID and now >= S.nextAttRetry then
			S.eyeAttID = findEyeAttachment(ply)
			S.nextAttRetry = now + EYE_ATT_RETRY_INTERVAL
		end
		return S.headBone
	end

	restoreHeadPass(true)
	S.lastModel = mdl
	S.lastBoneCount = boneCount
	S.headBone = findHeadBone(ply, boneCount)
	S.headSubtree = {}
	S.eyeAttID = findEyeAttachment(ply)
	S.nextAttRetry = now + EYE_ATT_RETRY_INTERVAL

	if S.headBone and S.headBone >= 0 then
		buildHeadSubtree(ply, S.headBone)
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
		return
	end

	-- Hit from front pitches head back (-pitch), hit from right rolls head left (-roll)
	S.flinchPitch = -dirFwd * 3.4 + (math_random() - 0.5) * 0.8
	S.flinchYaw = -dirRight * 2.2 + (math_random() - 0.5) * 0.6
	S.flinchRoll = -dirRight * 4.2 + (math_random() - 0.5) * 0.8
end

net.Receive(NET.FLINCH, function()
	local amount = net.ReadFloat()
	local dirFwd = net.ReadInt(8) / 127
	local dirRight = net.ReadInt(8) / 127

	if not isFiniteNumber(amount) or amount < 0 then return end

	S.lastNetFlinchTime = CurTime()
	if not CFG.flinch or S.camWeight <= 0.05 then return end

	local ply = LocalPlayer()
	if IsValid(ply) and ply:Alive() then
		S.lastHealth = ply:Health()
	end

	triggerFlinch(amount, dirFwd, dirRight)
end)

local function updateHeartbeatAudio(ply, now, dt, active, curHealth)
	local audio = S.heartAudio
	if active then
		local severity = math_Clamp(((CRIT_HP + 1) - curHealth) / CRIT_HP, 0, 1)
		S.heartIntensity = Lerp(damp(4, dt), S.heartIntensity, severity)

		local beatsPerSec = 1.15 + severity * 0.85
		S.heartPhase = (S.heartPhase + dt * beatsPerSec) % 1.0

		local d1 = (S.heartPhase - 0.1) * 16
		local d2 = (S.heartPhase - 0.28) * 18
		local beat = math_exp(-d1 * d1) + 0.55 * math_exp(-d2 * d2)
		S.heartPulse = math_Clamp(beat, 0, 1)

		local targetVol = (0.15 + 0.35 * S.heartIntensity) * S.camWeight
		audio.vol = math_Approach(audio.vol, targetVol, dt * 1.5)
		local pitch = 92 + S.heartIntensity * 26
		updateLoopSound(audio, ply, SOUND_HEARTBEAT_LOOP, now, audio.vol, pitch)

		return -(S.heartIntensity * 1.4 + S.heartPulse * S.heartIntensity * 2.2)
	end

	S.heartIntensity = Lerp(damp(5, dt), S.heartIntensity, 0)
	S.heartPulse = Lerp(damp(8, dt), S.heartPulse, 0)
	audio.vol = math_Approach(audio.vol, 0, dt * 2.0)
	if audio.patch then
		local pitch = 92 + S.heartIntensity * 26
		updateLoopSound(audio, ply, SOUND_HEARTBEAT_LOOP, now, audio.vol, pitch)
	end

	return 0
end

local function updateWindAudio(ply, now, dt, totalSpeed, underwater, noclip)
	local audio = S.windAudio
	local canPlay = CFG.wind_rush and S.camWeight > 0.1 and not underwater and not noclip
	local overThresh = canPlay
		and (totalSpeed > WIND_START_SPEED or (audio.vol > 0.01 and totalSpeed > WIND_STOP_SPEED))
	local targetVol = 0
	if overThresh then
		targetVol = math_Clamp((totalSpeed - WIND_STOP_SPEED) / WIND_SPEED_SPAN, 0, WIND_MAX_VOL) * S.camWeight
	end

	audio.vol = math_Approach(audio.vol, targetVol, dt * (overThresh and 2.2 or 3.5))
	local pitch = WIND_BASE_PITCH + math_Clamp((totalSpeed - WIND_STOP_SPEED) * WIND_PITCH_SCALE, 0, WIND_MAX_PITCH_ADD)
	updateLoopSound(audio, ply, SOUND_WIND_LOOP, now, audio.vol, pitch)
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

local function applyWeaponCalcView(ply, activeWep, origin, angles, fov)
	if not IsValid(activeWep) or not isfunction(activeWep.CalcView) or activeWep.IsIC2Hands then
		return origin, angles, fov
	end

	SCRATCH.wepOrigin:Set(origin)
	SCRATCH.wepAngles:Set(angles)

	S.inWeaponCalcView = true
	local ok, wOrigin, wAngles, wFov = pcall(
		activeWep.CalcView, activeWep, ply, SCRATCH.wepOrigin, SCRATCH.wepAngles, fov
	)
	S.inWeaponCalcView = false

	if not ok then
		local class = activeWep:GetClass()
		if not loggedWepErrors[class] then
			loggedWepErrors[class] = true
			ErrorNoHalt("IC2: weapon CalcView error in ", class, ": ", wOrigin, "\n")
		end
		return origin, angles, fov
	end

	local outOrigin = isFiniteVector(wOrigin) and wOrigin or origin
	local outAngles = isFiniteAngle(wAngles) and wAngles or angles
	local outFov = isFiniteNumber(wFov) and wFov or fov

	return outOrigin, outAngles, outFov
end

local function computeHeadOffsets(ply, baseEyePos, baseEyeAng, dt)
	local rawOffX, rawOffY, rawOffZ = 0, 0, 0
	local headDeltaP, headDeltaY, headDeltaR = 0, 0, 0

	local att = S.eyeAttID and ply:GetAttachment(S.eyeAttID)
	if att and att.Pos and not att.Pos:IsZero() and att.Pos:DistToSqr(baseEyePos) < EYE_OFFSET_MAX_DIST_SQR then
		local minOffZ = baseEyeAng.p > LOOK_DOWN_START_PITCH and LOOK_DOWN_MIN_OFF_Z or -EYE_OFFSET_MAX_Z
		rawOffX = math_Clamp(att.Pos.x - baseEyePos.x, -EYE_OFFSET_MAX_XY, EYE_OFFSET_MAX_XY)
		rawOffY = math_Clamp(att.Pos.y - baseEyePos.y, -EYE_OFFSET_MAX_XY, EYE_OFFSET_MAX_XY)
		rawOffZ = math_Clamp(att.Pos.z - baseEyePos.z, minOffZ, EYE_OFFSET_MAX_Z)

		if CFG.realism and isFiniteAngle(att.Ang) then
			local dp = math_AngleDifference(att.Ang.p, baseEyeAng.p)
			local dy = math_AngleDifference(att.Ang.y, baseEyeAng.y)
			local dr = math_AngleDifference(att.Ang.r, baseEyeAng.r)

			local maxDiv = math_max(math_abs(dp), math_abs(dy), math_abs(dr))
			local fade = 1 - math_Clamp((maxDiv - REALISM_FADE_START_DEG) / REALISM_FADE_SPAN_DEG, 0, 1)
			if fade > 0 then
				headDeltaP = math_Clamp(dp, -REALISM_MAX_PITCH, REALISM_MAX_PITCH) * fade
				headDeltaY = math_Clamp(dy, -REALISM_MAX_YAW, REALISM_MAX_YAW) * fade
				headDeltaR = math_Clamp(dr, -REALISM_MAX_ROLL, REALISM_MAX_ROLL) * fade
			end
		end
	end

	-- High-pass filter head roll so sustained two-handed rifle cant decays to level horizon
	S.headRollBase = Lerp(damp(ROLL_HIGHPASS_RATE, dt), S.headRollBase, headDeltaR)
	local hpHeadRoll = headDeltaR - S.headRollBase

	local eyeRate = math_Clamp(CFG.smooth * 1.15, 6, 30)
	if not S.hasEyeOff then
		S.smoothEyeOff.x = rawOffX
		S.smoothEyeOff.y = rawOffY
		S.smoothEyeOff.z = rawOffZ
		S.hasEyeOff = true
	else
		local posAlpha = damp(eyeRate, dt)
		S.smoothEyeOff.x = Lerp(posAlpha, S.smoothEyeOff.x, rawOffX)
		S.smoothEyeOff.y = Lerp(posAlpha, S.smoothEyeOff.y, rawOffY)
		S.smoothEyeOff.z = Lerp(posAlpha, S.smoothEyeOff.z, rawOffZ)
	end

	SCRATCH.eyePos.x = baseEyePos.x + S.smoothEyeOff.x
	SCRATCH.eyePos.y = baseEyePos.y + S.smoothEyeOff.y
	SCRATCH.eyePos.z = baseEyePos.z + S.smoothEyeOff.z

	local angAlpha = damp(CFG.smooth, dt)
	local scale = CFG.intensity
	S.smoothHeadP = Lerp(angAlpha, S.smoothHeadP, headDeltaP * scale)
	S.smoothHeadY = Lerp(angAlpha, S.smoothHeadY, headDeltaY * scale)
	S.smoothHeadR = Lerp(angAlpha, S.smoothHeadR, hpHeadRoll * scale)

	SCRATCH.targetAng.p = baseEyeAng.p + S.smoothHeadP
	SCRATCH.targetAng.y = baseEyeAng.y + S.smoothHeadY
	SCRATCH.targetAng.r = baseEyeAng.r + S.smoothHeadR
end

local function updateBodyClipTrace(ply, activeWep, baseEyePos, noclip, blend, now)
	if noclip then
		S.camBlocked = false
		S.blockPinched = false
		return SCRATCH.camPos
	end

	if blend == 0 and not S.camBlocked then
		S.blockPinched = false
		return SCRATCH.camPos
	end

	local heldEnt = nil
	if IsValid(activeWep) and isfunction(activeWep.GetCarrying) then
		local ok, res = pcall(activeWep.GetCarrying, activeWep)
		if ok and IsValid(res) then heldEnt = res end
	end
	packCameraFilter(ply, activeWep, heldEnt)

	TRACE_CAM.start:Set(baseEyePos)
	TRACE_CAM.endpos:Set(SCRATCH.camPos)
	util_TraceHull(TRACE_CAM)

	CAM_FILTER[1] = nil
	CAM_FILTER[2] = nil
	CAM_FILTER[3] = nil

	if CAM_TRACE_OUT.StartSolid then
		S.camBlocked = true
		S.blockPinched = true
		S.blockFade = true
		S.blockReleaseAt = now + BLOCK_HOLD_TIME
		return baseEyePos
	end

	if CAM_TRACE_OUT.Hit then
		local hitPos = CAM_TRACE_OUT.HitPos
		local dx = hitPos.x - baseEyePos.x
		local dy = hitPos.y - baseEyePos.y
		local dz = hitPos.z - baseEyePos.z
		local distSqr = dx * dx + dy * dy + dz * dz
		local thresholdSqr = S.camBlocked and BLOCK_EXIT_RADIUS_SQR or BLOCK_ENTER_RADIUS_SQR

		if distSqr < thresholdSqr then
			S.camBlocked = true
			S.blockPinched = true
			S.blockFade = true
			S.blockReleaseAt = now + BLOCK_HOLD_TIME
		elseif now >= S.blockReleaseAt then
			S.camBlocked = false
			S.blockPinched = false
		end

		return hitPos
	end

	if now >= S.blockReleaseAt then
		S.camBlocked = false
		S.blockPinched = false
	end

	return SCRATCH.camPos
end

local function hardStopCamera(angles, health)
	S.camWeight = 0
	S.lastCalcFrame = -10
	S.lastSimFrame = -10
	S.drawBody = false
	S.hideVM = false
	S.inADSHandoff = false
	restoreHeadPass(true)
	stopAllSounds()
	resetDynamicState(angles, health)
end

hook.Add("CalcView", "IC2_CalcView", function(ply, origin, angles, fov)
	if S.inWeaponCalcView or ply ~= LocalPlayer() or not IsValid(ply) then return end
	if render_GetRenderTarget() ~= nil then return end

	if not ply:Alive() then
		hardStopCamera(angles, 0)
		return
	end

	local curFrame = FrameNumber()
	local isNewSimFrame = curFrame ~= S.lastSimFrame
	local wasStale = (curFrame - S.lastCalcFrame) > 2
	local rawDt = FrameTime()
	local dt = math_Clamp(rawDt, RAW_DT_MIN, SIM_DT_MAX)
	local doDerivatives = rawDt >= RAW_DT_MIN and rawDt <= RAW_DT_DERIV_MAX
	local now = CurTime()

	local canImmerse, isAiming, aimProgress, instantExit = getImmerseState(ply)
	if instantExit then
		hardStopCamera(angles, ply:Health())
		return
	end

	if isNewSimFrame then
		S.lastSimFrame = curFrame

		local contADS = aimProgress ~= nil
			and (isAiming or aimProgress > 0.001)
			and CFG.ads_mode == 0
			and SV_CVARS.ads.cvar:GetBool()
		if contADS then
			local target = math_Clamp(1 - aimProgress, 0, 1)
			if S.camBlocked then
				S.camWeight = math_Approach(S.camWeight, 0, dt * CAM_BLOCK_FADE_RATE)
			elseif S.blockFade then
				S.camWeight = math_Approach(S.camWeight, target, dt * CAM_BLOCK_FADE_RATE)
				if S.camWeight == target then
					S.blockFade = false
				end
			else
				S.camWeight = target
			end
			S.lastAimProgress = aimProgress
		else
			local target = canImmerse and not S.camBlocked and 1 or 0
			local rate = isAiming and math_max(CFG.transition * 2.5, 10) or CFG.transition
			if S.camBlocked or S.blockFade then
				rate = math_min(rate, CAM_BLOCK_FADE_RATE)
			end
			S.camWeight = math_Approach(S.camWeight, target, dt * rate)
			if S.camWeight == target and not S.camBlocked then
				S.blockFade = false
			end
			S.lastAimProgress = aimProgress ~= nil and aimProgress or (1 - S.camWeight)
		end
	end

	updateModelCache(ply, now)

	if not canImmerse and S.camWeight < 0.002 then
		hardStopCamera(angles, ply:Health())
		return
	end

	S.lastCalcFrame = curFrame
	if wasStale then
		S.hasLastEyeYaw = false
		S.hasEyeOff = false
		S.hasVelSample = false
	end

	local activeWep = ply:GetActiveWeapon()
	if S.wmRefWep ~= activeWep then
		resetWeaponPoseCache()
	end

	local vmanipActive = isVManipActive()
	local adsWantsVM = CFG.ads_mode == 0 and SV_CVARS.ads.cvar:GetBool()
	local inADSHandoff = adsWantsVM
		and (isAiming or (aimProgress ~= nil and aimProgress > ADS_VM_HANDOFF_THRESHOLD))
	S.inADSHandoff = inADSHandoff

	if vmanipActive or S.blockPinched then
		S.drawBody = false
		S.hideVM = false
	elseif CFG.hide_viewmodel then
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

	local baseOrigin, baseAngles, baseFov = applyWeaponCalcView(ply, activeWep, origin, angles, fov)
	local baseEyePos = ply:EyePos()
	local baseEyeAng = ply:EyeAngles()
	local punchAng = ply:GetViewPunchAngles()

	local shakeAngP = math_Clamp(
		math_AngleDifference(baseAngles.p, baseEyeAng.p + punchAng.p),
		-MAX_SHAKE_ANG, MAX_SHAKE_ANG
	)
	local shakeAngY = math_Clamp(
		math_AngleDifference(baseAngles.y, baseEyeAng.y + punchAng.y),
		-MAX_SHAKE_ANG, MAX_SHAKE_ANG
	)
	local shakeAngR = math_Clamp(
		math_AngleDifference(baseAngles.r, baseEyeAng.r + punchAng.r),
		-MAX_SHAKE_ANG, MAX_SHAKE_ANG
	)

	if not S.hasLastEyeYaw then
		S.lastEyeYaw = baseEyeAng.y
		S.hasLastEyeYaw = true
	end

	computeHeadOffsets(ply, baseEyePos, baseEyeAng, dt)

	local vel = ply:GetVelocity()
	local plyPos = ply:GetPos()
	local speed2D = vel:Length2D()
	local totalSpeed = vel:Length()
	local onGround = ply:OnGround()
	local noclip = ply:GetMoveType() == MOVETYPE_NOCLIP
	local underwater = ply:WaterLevel() >= 3
	local intensity = CFG.intensity

	local totalLeanRoll = 0
	if isNewSimFrame then
		if CFG.roll_lean then
			if doDerivatives then
				local yawDelta = math_Clamp(math_AngleDifference(baseEyeAng.y, S.lastEyeYaw), -25, 25)
				local turnTarget = math_Clamp(-(yawDelta / rawDt) * 0.012, -3.5, 3.5)
				S.currentTurnRoll = Lerp(damp(12, dt), S.currentTurnRoll, turnTarget)
			else
				S.currentTurnRoll = Lerp(damp(8, dt), S.currentTurnRoll, 0)
			end
			local strafeSpeed = vel:Dot(ply:GetRight())
			local strafeTarget = math_Clamp(strafeSpeed * 0.01, -2.8, 2.8)
			S.currentStrafeRoll = Lerp(damp(10, dt), S.currentStrafeRoll, strafeTarget)
			totalLeanRoll = (S.currentTurnRoll + S.currentStrafeRoll) * intensity
		else
			S.currentTurnRoll = 0
			S.currentStrafeRoll = 0
		end
		S.lastEyeYaw = baseEyeAng.y

		if CFG.landing_dip and not noclip and not underwater then
			if onGround and not S.wasOnGround and S.lastVelZ < LANDING_MIN_VEL_Z then
				local impact = math_Clamp(-S.lastVelZ, -LANDING_MIN_VEL_Z, LANDING_MAX_VEL_Z)
				S.landingDipTarget = math_Clamp((impact - 120) / 130, 0.4, 5.0) * intensity
			end
			S.landingDipTarget = math_Approach(S.landingDipTarget, 0, dt * 16)
			S.landingDip = Lerp(damp(18, dt), S.landingDip, S.landingDipTarget)
		else
			S.landingDipTarget = 0
			S.landingDip = 0
		end
		S.wasOnGround = onGround
		S.lastVelZ = vel.z

		if CFG.breathing then
			local targetBreathScale = speed2D > 30 and 0.25 or 1.0
			if ply:Crouching() then
				targetBreathScale = targetBreathScale * 0.55
			end
			S.breathScale = Lerp(damp(5, dt), S.breathScale, targetBreathScale)
			S.breathPhase = (S.breathPhase + dt * 1.75) % (math_pi * 200)
		end

		local teleported = S.hasVelSample and plyPos:DistToSqr(S.lastPlyPos) > MAX_TELEPORT_DIST_SQR
		S.lastPlyPos:Set(plyPos)
		if CFG.gforce and not noclip then
			if not S.hasVelSample or teleported then
				S.smoothVel:Set(vel)
				S.lastSmoothVel:Set(vel)
				S.hasVelSample = true
			else
				local vAlpha = damp(14, dt)
				S.smoothVel.x = Lerp(vAlpha, S.smoothVel.x, vel.x)
				S.smoothVel.y = Lerp(vAlpha, S.smoothVel.y, vel.y)
				S.smoothVel.z = Lerp(vAlpha, S.smoothVel.z, vel.z)
			end

			if doDerivatives and not teleported then
				SCRATCH.accel.x = (S.smoothVel.x - S.lastSmoothVel.x) / rawDt
				SCRATCH.accel.y = (S.smoothVel.y - S.lastSmoothVel.y) / rawDt
				SCRATCH.accel.z = 0
				local fwdAccel = SCRATCH.accel:Dot(ply:GetForward())
				local gTarget = math_Clamp(-fwdAccel * 0.0028, -2.2, 2.2) * intensity
				S.currentGforcePitch = Lerp(damp(8, dt), S.currentGforcePitch, gTarget)
			else
				S.currentGforcePitch = Lerp(damp(8, dt), S.currentGforcePitch, 0)
			end
			S.lastSmoothVel:Set(S.smoothVel)
		else
			S.currentGforcePitch = 0
			S.hasVelSample = false
		end

		if CFG.footstep_bob then
			local movingOnGround = onGround and not noclip and speed2D > BOB_MIN_SPEED
			local targetBobWeight = movingOnGround and math_Clamp(speed2D / BOB_FULL_SPEED, 0, 1) or 0
			S.bobWeight = Lerp(damp(10, dt), S.bobWeight, targetBobWeight)
			if S.bobWeight > 0.005 then
				local stepRate = math_Clamp(speed2D * 0.032, 4.5, 12.5)
				S.footstepPhase = (S.footstepPhase + dt * stepRate) % (math_pi * 200)
			end
		else
			S.bobWeight = 0
		end

		if CFG.speed_fov then
			local fovTarget = totalSpeed > SPEED_FOV_START
				and math_Clamp((totalSpeed - SPEED_FOV_START) / SPEED_FOV_SPAN, 0, SPEED_FOV_MAX) * intensity
				or 0
			S.currentSpeedFOV = Lerp(damp(6, dt), S.currentSpeedFOV, fovTarget)
		else
			S.currentSpeedFOV = 0
		end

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

		if CFG.saccades and speed2D < SACCADE_MAX_SPEED and onGround then
			if now > S.nextSaccade then
				S.nextSaccade = now + math_random(12, 26) * 0.1
				S.targetSaccadePitch = (math_random() - 0.5) * 0.35 * intensity
				S.targetSaccadeYaw = (math_random() - 0.5) * 0.5 * intensity
			end
			local sAlpha = damp(10, dt)
			S.saccadePitch = Lerp(sAlpha, S.saccadePitch, S.targetSaccadePitch)
			S.saccadeYaw = Lerp(sAlpha, S.saccadeYaw, S.targetSaccadeYaw)
		else
			local sAlpha = damp(8, dt)
			S.saccadePitch = Lerp(sAlpha, S.saccadePitch, 0)
			S.saccadeYaw = Lerp(sAlpha, S.saccadeYaw, 0)
		end
	elseif CFG.roll_lean then
		totalLeanRoll = (S.currentTurnRoll + S.currentStrafeRoll) * intensity
	end

	local breathPitch, breathRoll, breathZ = 0, 0, 0
	if CFG.breathing then
		breathPitch = math_sin(S.breathPhase) * 0.22 * S.breathScale * intensity
		breathRoll = math_cos(S.breathPhase * 0.85) * 0.14 * S.breathScale * intensity
		breathZ = math_sin(S.breathPhase) * 0.16 * S.breathScale * intensity
	end

	local bobYaw, bobZ = 0, 0
	if CFG.footstep_bob and S.bobWeight > 0.005 then
		bobYaw = math_sin(S.footstepPhase) * 0.35 * S.bobWeight * intensity
		bobZ = math_abs(math_cos(S.footstepPhase)) * 0.45 * S.bobWeight * intensity
	end

	local curHealth = ply:Health()
	local heartActive = CFG.heartbeat and curHealth > 0 and curHealth <= CRIT_HP
	local heartPulseFOV = 0
	if isNewSimFrame then
		heartPulseFOV = updateHeartbeatAudio(ply, now, dt, heartActive, curHealth)
		updateWindAudio(ply, now, dt, totalSpeed, underwater, noclip)
	elseif heartActive then
		heartPulseFOV = -(S.heartIntensity * 1.4 + S.heartPulse * S.heartIntensity * 2.2)
	end

	SCRATCH.shakePos.x = baseOrigin.x - baseEyePos.x
	SCRATCH.shakePos.y = baseOrigin.y - baseEyePos.y
	SCRATCH.shakePos.z = baseOrigin.z - baseEyePos.z
	if SCRATCH.shakePos:LengthSqr() > MAX_SHAKE_DIST_SQR then
		SCRATCH.shakePos:Normalize()
		SCRATCH.shakePos:Mul(MAX_SHAKE_DIST)
	end

	local adsLerp = 0
	if CFG.ads_mode == 2 and isAiming then
		adsLerp = smoothStep(aimProgress ~= nil and aimProgress or 1)
	end

	local ox = Lerp(adsLerp, CFG.offset_x, CFG.ads_offset_x)
	local oy = Lerp(adsLerp, CFG.offset_y, CFG.ads_offset_y)
	local oz = Lerp(adsLerp, CFG.offset_z, CFG.ads_offset_z)
	local dynZ = -S.landingDip + breathZ - bobZ

	-- Keep forward clearance horizontal so pitching straight down never dives into the torso
	SCRATCH.yawAng.p = 0
	SCRATCH.yawAng.y = baseEyeAng.y
	SCRATCH.yawAng.r = 0
	local yawFwd = SCRATCH.yawAng:Forward()
	local yawRgt = SCRATCH.yawAng:Right()
	local eyeFwdDist = (SCRATCH.eyePos.x - baseEyePos.x) * yawFwd.x
		+ (SCRATCH.eyePos.y - baseEyePos.y) * yawFwd.y
	local downT = math_Clamp((baseEyeAng.p - LOOK_DOWN_START_PITCH) / LOOK_DOWN_SPAN_PITCH, 0, 1)
	local minFwd = EYE_BASE_FORWARD + downT * LOOK_DOWN_MIN_FWD
	local totalFwd = math_max(0, minFwd - eyeFwdDist) + ox

	SCRATCH.camPos.x = SCRATCH.eyePos.x + SCRATCH.shakePos.x + yawFwd.x * totalFwd + yawRgt.x * oy
	SCRATCH.camPos.y = SCRATCH.eyePos.y + SCRATCH.shakePos.y + yawFwd.y * totalFwd + yawRgt.y * oy
	SCRATCH.camPos.z = SCRATCH.eyePos.z + SCRATCH.shakePos.z + oz + dynZ

	local blend = smoothStep(S.camWeight)
	local hitPos = updateBodyClipTrace(ply, activeWep, baseEyePos, noclip, blend, now)
	if S.blockPinched then
		blend = 0
		S.drawBody = false
		S.hideVM = false
	elseif not vmanipActive and not inADSHandoff then
		S.drawBody = S.camWeight > 0.05
		S.hideVM = CFG.hide_viewmodel and S.drawBody or false
	end

	lerpVectorInPlace(VIEW_DATA.origin, blend, baseOrigin, hitPos)

	SCRATCH.desiredAng.p = SCRATCH.targetAng.p + punchAng.p + shakeAngP
	SCRATCH.desiredAng.y = SCRATCH.targetAng.y + punchAng.y + shakeAngY
	SCRATCH.desiredAng.r = SCRATCH.targetAng.r + punchAng.r + shakeAngR
	lerpAngleInPlace(VIEW_DATA.angles, blend, baseAngles, SCRATCH.desiredAng)

	local flinchAmt = S.flinchIntensity * intensity
	local procPitch = math_Clamp(
		breathPitch + S.currentGforcePitch + S.saccadePitch,
		-MAX_PROC_PITCH, MAX_PROC_PITCH
	)
	local procRoll = math_Clamp(totalLeanRoll + breathRoll, -MAX_PROC_ROLL, MAX_PROC_ROLL)
	VIEW_DATA.angles.p = VIEW_DATA.angles.p + (procPitch + S.flinchPitch * flinchAmt) * blend
	VIEW_DATA.angles.y = VIEW_DATA.angles.y + (bobYaw + S.flinchYaw * flinchAmt + S.saccadeYaw) * blend
	VIEW_DATA.angles.r = VIEW_DATA.angles.r + (procRoll + S.flinchRoll * flinchAmt) * blend
	VIEW_DATA.angles:Normalize()
	VIEW_DATA.angles.p = math_Clamp(VIEW_DATA.angles.p, -89, 89)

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
	if bit_band(flags or 0, STUDIO_SSAO_FLAG) ~= 0 then return end
	if render_GetRenderTarget() ~= nil then return end
	if ply:GetModel() ~= S.lastModel or ply:GetBoneCount() ~= S.lastBoneCount then return end
	if S.headBone >= S.lastBoneCount then return end

	S.isHeadHiddenThisPass = true
	S.hiddenHeadPly = ply
	S.hiddenHeadModel = S.lastModel
	collapseHeadSubtree(ply, true)
end)

hook.Add("ARC9_TPIK_PostSolve", "IC2_HideHeadAfterTPIK", function(_, ply)
	if S.isHeadHiddenThisPass and ply == S.hiddenHeadPly then
		collapseHeadSubtree(ply, false)
	end
end)

local function captureMirroredWorldModelPose(ply)
	if not SV_CVARS.ads.cvar:GetBool() or CFG.ads_mode ~= 0 then
		resetWeaponPoseCache()
		return
	end

	local wep = ply:GetActiveWeapon()
	if not IsValid(wep) or not wep.ARC9 or not wep.MirrorVMWM or not isfunction(wep.GetWM) then
		resetWeaponPoseCache()
		return
	end

	local wm = wep:GetWM()
	local vm = ply:GetViewModel()
	if not IsValid(wm) or not IsValid(vm) then return end

	local wmModel = wm:GetModel()
	if not wmModel or wmModel == "" or wmModel ~= vm:GetModel() then
		resetWeaponPoseCache()
		return
	end

	local wmPos = wm:GetPos()
	if wmPos:IsZero() then return end

	local wmAng = wm:GetAngles()
	local lPos, lAng = WorldToLocal(wmPos, wmAng, VIEW_DATA.origin, VIEW_DATA.angles)
	if lPos:LengthSqr() > WM_MAX_LOCAL_DIST_SQR then return end

	local cPos = WorldToLocal(wm:WorldSpaceCenter(), wmAng, VIEW_DATA.origin, VIEW_DATA.angles)
	if cPos.x <= 1 or cPos.x > WM_MAX_FORWARD_DIST then return end

	S.wmLocalPos:Set(lPos)
	S.wmLocalCenter:Set(cPos)
	S.wmLocalAng:Set(lAng)
	S.wmRefWorldFov = VIEW_DATA.fov
	local vmScale = math_Clamp(vm:GetModelScale() or 1, WM_MIN_SCALE, WM_MAX_SCALE)
	S.wmScale = math_Clamp(wm:GetModelScale() or 1, WM_MIN_SCALE, WM_MAX_SCALE) / vmScale
	S.wmRefWep = wep
	S.wmRefModel = wmModel
	S.wmValid = true
end

hook.Add("PostPlayerDraw", "IC2_HideHeadPost", function(ply, flags)
	if S.isHeadHiddenThisPass and ply == S.hiddenHeadPly then
		restoreHeadPass(false)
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

hook.Add("CalcViewModelView", "IC2_SmoothADSVMHandoff", function(wep, vm, oldEyePos, oldEyeAng, eyePos, eyeAng)
	if not IsValid(wep) or not IsValid(vm) then return end
	if not isActiveThisFrame() or not CFG.hide_viewmodel or S.hideVM or not S.inADSHandoff then return end
	if S.blockPinched or isVManipActive() then return end
	if not S.wmValid or S.wmRefWep ~= wep or S.wmRefModel ~= vm:GetModel() then return end

	local progress = math_Clamp(S.lastAimProgress, 0, 1)
	if progress >= ADS_VM_MATCH_END then return end

	local matchWeight = 1 - smoothStep(progress / ADS_VM_MATCH_END)
	if matchWeight <= 0.001 then return end

	SCRATCH.vmResPos:Set(eyePos)
	SCRATCH.vmResAng:Set(eyeAng)
	local vmOrigin, vmAngles = SCRATCH.vmResPos, SCRATCH.vmResAng
	if isfunction(wep.GetViewModelPosition) then
		SCRATCH.vmEyePos:Set(eyePos)
		SCRATCH.vmEyeAng:Set(eyeAng)
		local ok, p, a = pcall(wep.GetViewModelPosition, wep, SCRATCH.vmEyePos, SCRATCH.vmEyeAng)
		if ok then
			if isFiniteVector(p) then SCRATCH.vmResPos:Set(p) end
			if isFiniteAngle(a) then SCRATCH.vmResAng:Set(a) end
		end
	end

	if isfunction(wep.CalcViewModelView) then
		SCRATCH.vmOldPos:Set(oldEyePos)
		SCRATCH.vmOldAng:Set(oldEyeAng)
		SCRATCH.vmEyePos:Set(eyePos)
		SCRATCH.vmEyeAng:Set(eyeAng)
		local ok, p, a = pcall(
			wep.CalcViewModelView, wep, vm,
			SCRATCH.vmOldPos, SCRATCH.vmOldAng,
			SCRATCH.vmEyePos, SCRATCH.vmEyeAng
		)
		if ok then
			if isFiniteVector(p) then SCRATCH.vmResPos:Set(p) end
			if isFiniteAngle(a) then SCRATCH.vmResAng:Set(a) end
		end
	end

	-- Read cached SmoothedViewModelFOV instead of GetViewModelFOV() to avoid advancing smoothing twice
	local rawVmFov = wep.SmoothedViewModelFOV or wep.ViewModelFOV
	local vmFov = isFiniteNumber(rawVmFov) and math_Clamp(rawVmFov, 20, 120) or DEFAULT_VM_FOV
	local worldFov = math_Clamp(S.wmRefWorldFov or 90, 20, 130)
	local tanW = math_tan(worldFov * DEG2RAD_HALF)
	local tanVM = math_tan(vmFov * DEG2RAD_HALF)
	if tanVM <= 0.001 then return vmOrigin, vmAngles end

	local invScale = 1 / math_max(S.wmScale, 0.25)
	local fovRatio = math_Clamp(tanW / tanVM, 0.5, 2.5)
	local lPos = S.wmLocalPos
	local cPos = S.wmLocalCenter

	S.vmMatchLocalPos.x = (cPos.x * fovRatio - (cPos.x - lPos.x)) * invScale
	S.vmMatchLocalPos.y = lPos.y * invScale
	S.vmMatchLocalPos.z = lPos.z * invScale

	local wmMatchPos, wmMatchAng = LocalToWorld(S.vmMatchLocalPos, S.wmLocalAng, eyePos, eyeAng)
	if wmMatchPos:DistToSqr(vmOrigin) > WM_MAX_LOCAL_DIST_SQR then
		return vmOrigin, vmAngles
	end

	lerpVectorInPlace(S.vmBlendPos, matchWeight, vmOrigin, wmMatchPos)
	lerpAngleInPlace(S.vmBlendAng, matchWeight, vmAngles, wmMatchAng)

	return S.vmBlendPos, S.vmBlendAng
end)

hook.Add("PostDrawOpaqueRenderables", "IC2_HideHeadSafety3D", function()
	if S.isHeadHiddenThisPass and render_GetRenderTarget() == nil then
		restoreHeadPass(false)
	end
end)

hook.Add("PostDrawTranslucentRenderables", "IC2_HideHeadSafetyTranslucent", function()
	if S.isHeadHiddenThisPass and render_GetRenderTarget() == nil then
		restoreHeadPass(false)
	end
end)

hook.Add("PostRender", "IC2_HideHeadSafetyFrame", function()
	if S.isHeadHiddenThisPass then
		restoreHeadPass(false)
	end
end)

hook.Add("PreDrawViewModel", "IC2_HideViewModel", function(vm, ply, wep)
	if ply == LocalPlayer() and vm == ply:GetViewModel() and shouldHideViewModel(ply, wep) then
		return true
	end
end)

hook.Add("PreDrawPlayerHands", "IC2_HidePlayerHands", function(_, _, ply, wep)
	if ply == LocalPlayer() and shouldHideViewModel(ply, wep) then
		return true
	end
end)

hook.Add("Think", "IC2_Watchdog", function()
	local ply = LocalPlayer()
	local stale = (FrameNumber() - S.lastCalcFrame) > WATCHDOG_STALE_FRAMES

	if not IsValid(ply) or not ply:Alive() or stale then
		if S.isHeadHiddenThisPass then
			restoreHeadPass(true)
		end
		if S.windAudio.patch or S.heartAudio.patch then
			stopAllSounds()
		end
		if stale and S.camWeight > 0 then
			S.camWeight = 0
			resetDynamicState(nil, IsValid(ply) and ply:Health() or 100)
		end
	end
end)

hook.Add("ShutDown", "IC2_ShutDown", function()
	restoreHeadPass(true)
	stopAllSounds()
end)

hook.Add("OnReloaded", "IC2_OnReloaded", function()
	restoreHeadPass(true)
	stopAllSounds()
end)
