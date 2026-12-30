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
local math_sqrt = math.sqrt
local math_random = math.random
local math_pi = math.pi
local math_AngleDifference = math.AngleDifference
local WorldToLocal = WorldToLocal
local LocalToWorld = LocalToWorld
local ScrW = ScrW
local ScrH = ScrH

local bit_band = bit.band
local string_find = string.find
local string_lower = string.lower
local util_TraceHull = util.TraceHull
local util_TraceLine = util.TraceLine
local render_GetRenderTarget = render.GetRenderTarget
local render_MaterialOverrideByIndex = render.MaterialOverrideByIndex
local render_EnableClipping = render.EnableClipping
local render_PushCustomClipPlane = render.PushCustomClipPlane
local render_PopCustomClipPlane = render.PopCustomClipPlane
local render_SetBlend = render.SetBlend
local render_GetBlend = render.GetBlend

local C = {
	STUDIO_SHADOW_FLAG = STUDIO_SHADOWDEPTHTEXTURE or 1073741824,
	STUDIO_SSAO_FLAG = STUDIO_SSAODEPTHTEXTURE or 134217728,
	DEG2RAD_HALF = math_pi / 360,

	SOUND_WIND_LOOP = "ambient/levels/canals/tunnel_wind_loop1.wav",
	SOUND_HEARTBEAT_LOOP = "player/heartbeat1.wav",
	SOUND_UPDATE_INTERVAL = 0.065,
	SOUND_VOL_DELTA = 0.015,
	SOUND_PITCH_DELTA = 1.0,
	SOUND_RETRY_COOLDOWN = 0.5,

	WIND_START_SPEED = 460,
	WIND_STOP_SPEED = 420,
	WIND_SPEED_SPAN = 400,
	WIND_MAX_VOL = 0.45,
	WIND_BASE_PITCH = 90,
	WIND_PITCH_SCALE = 0.04,
	WIND_MAX_PITCH_ADD = 35,

	CRIT_HP = I.CRITICAL_HEALTH_THRESHOLD,
	FLINCH_FALLBACK_SUPPRESS = 0.65,
	WATCHDOG_STALE_FRAMES = 8,

	RAW_DT_MIN = 0.001,
	RAW_DT_DERIV_MAX = 0.04,
	SIM_DT_MAX = 0.05,
	MAX_TELEPORT_DIST_SQR = 10000,
	MAX_SHAKE_DIST = 12,
	MAX_SHAKE_DIST_SQR = 144,
	MAX_SHAKE_ANG = 15,

	EYE_OFFSET_MAX_XY = 18,
	EYE_OFFSET_MAX_Z = 20,
	EYE_OFFSET_MIN_Z = -10,
	EYE_OFFSET_MAX_DIST_SQR = 3600,
	EYE_ATT_RETRY_INTERVAL = 0.25,
	MAX_BONE_RETRIES = 4,

	BONE_SANITY_DIST_SQR = 1600,
	BASE_MIN_FWD = 2.5,
	TORSO_FWD_PAD_UPRIGHT = 1.5,
	TORSO_FWD_MAX = 11,
	DOWN_START_PITCH = 20,
	DOWN_SPAN_PITCH = 65,
	DOWN_EXTRA_FWD = 6.5,
	DOWN_CROUCH_FWD = 1.5,
	DOWN_FOV_PAD_SCALE = 1.2,
	DOWN_FOV_PAD_MAX = 1.0,
	UP_START_PITCH = 20,
	UP_SPAN_PITCH = 65,
	UP_EXTRA_FWD = 4.0,
	NO_HEAD_HIDE_EXTRA_FWD = 1.5,
	NECK_Z_PAD = 1.5,
	EYE_Z_FLOOR = -1.5,
	Z_FLOOR_CLAMP_MIN = -8.5,
	Z_FLOOR_CLAMP_MAX = 20.0,
	COLLAR_CLIP_START_PITCH = 38,
	COLLAR_CLIP_NECK_BLEND = 0.0,
	TORSO_PROX_FADE_PITCH = 45,
	TORSO_PROX_FADE_MIN = 4.0,
	TORSO_PROX_FADE_MAX = 7.0,
	MAX_CAM_DIST = 30,
	MIN_MODEL_SCALE = 0.5,
	MAX_MODEL_SCALE = 2.0,
	BODY_REF_SMOOTH_RATE = 10,
	CROUCH_SMOOTH_RATE = 14,
	ARC9_CROUCH_LIFT_Z = 2.6,
	WM_SANITY_DIST_SQR = 400,
	WM_ZNEAR_PAD = 0.35,
	ZNEAR_EXPAND_RATE = 10,

	REALISM_FADE_START_DEG = 28,
	REALISM_FADE_SPAN_DEG = 22,
	REALISM_PITCH_FADE_START = 45,
	REALISM_PITCH_FADE_SPAN = 30,
	REALISM_MAX_PITCH = 3.0,
	REALISM_MAX_YAW = 3.0,
	REALISM_MAX_ROLL = 3.5,
	ROLL_HIGHPASS_RATE = 2.0,
	MAX_PROC_PITCH = 4.5,
	MAX_PROC_ROLL = 5.0,
	MAX_FLINCH_PITCH = 5.0,
	MAX_FLINCH_YAW = 3.5,
	MAX_FLINCH_ROLL = 6.0,

	ADS_VM_HANDOFF_THRESHOLD = 0.002,
	ADS_BINARY_RATE = 5.0,
	NECK_TUCK_LERP = 0.35,
	NECK_TUCK_FALLBACK_Z = 4.0,
	CONT_ADS_RATE_MIN = 4,
	WALL_ZNEAR_PAD = 0.35,
	MIN_WALL_ZNEAR = 0.75,
	MAX_ZNEAR = 3.5,
	HORPLUS_VERT_RATIO = 0.75,

	LANDING_MIN_VEL_Z = -160,
	LANDING_MAX_VEL_Z = 850,
	BOB_MIN_SPEED = 20,
	BOB_FULL_SPEED = 250,
	SPEED_FOV_START = 220,
	SPEED_FOV_SPAN = 38,
	SPEED_FOV_MAX = 5.5,
	SACCADE_MAX_SPEED = 35,
}

-- Clean up any leaked handles from a previous hot-reload of cl_camera.lua
if I.CameraCleanup then
	pcall(I.CameraCleanup)
end

-- Non-zero scale >= 0.01 preserves invertible normal matrices (det = 1e-6) for AO/GI/SSR shaders
local VEC_HIDE = Vector(0.01, 0.01, 0.01)
local VEC_ONE = Vector(1, 1, 1)
local CLIP_DOWN = Vector(0, 0, -1)
local MAT_HEAD_INVIS = CreateMaterial("IC2_HeadInvis", "UnlitGeneric", {
	["$alpha"] = 0,
	["$translucent"] = 1,
	["$no_draw"] = 1,
	["$writez"] = 0,
})
local HULL_SIZE = 4.5
local HULL_MINS = Vector(-HULL_SIZE, -HULL_SIZE, -HULL_SIZE)
local HULL_MAXS = Vector(HULL_SIZE, HULL_SIZE, HULL_SIZE)
local RAY_SX = {0, 1, -1, 1, -1, 1, -1, 0, 0}
local RAY_SY = {0, 1, 1, -1, -1, 0, 0, 1, -1}

local HEAD_BONE_CANDIDATES = {
	"ValveBiped.Bip01_Head1",
	"ValveBiped.Bip01_Head",
	"bip_head",
	"Bip01_Head1",
	"Bip01_Head",
	"Head",
	"head",
}

local NECK_BONE_CANDIDATES = {
	"ValveBiped.Bip01_Neck1",
	"ValveBiped.Bip01_Neck",
	"bip_neck",
	"Bip01_Neck1",
	"Bip01_Neck",
	"Neck",
	"neck",
}

local SPINE_BONE_CANDIDATES = {
	"ValveBiped.Bip01_Spine4",
	"ValveBiped.Bip01_Spine2",
	"bip_spine_3",
	"bip_spine_2",
	"Bip01_Spine4",
	"Bip01_Spine2",
	"UpperChest",
	"Chest",
	"chest",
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
	"forward",
}

local HEAD_MAT_INCLUDE = {
	"facemap",
	"cylmap",
	"face",
	"head",
	"neck",
	"eyeball",
	"eyelash",
	"eyebrow",
	"mouth",
	"teeth",
	"tongue",
	"hair",
	"scalp",
	"beard",
	"mustache",
	"glasses",
	"glass2",
	"cornea",
	"pupil",
	"iris",
	"skull",
	"goggle",
}

local HEAD_MAT_EXCLUDE = {
	"body",
	"torso",
	"chest",
	"sheet",
	"suit",
	"coat",
	"jacket",
	"shirt",
	"vest",
	"armor",
	"armour",
	"arm",
	"hand",
	"glove",
	"finger",
	"wrist",
	"shoulder",
	"sleeve",
	"leg",
	"thigh",
	"calf",
	"pant",
	"trouser",
	"boot",
	"shoe",
	"foot",
	"uniform",
	"pelvis",
	"back",
	"belt",
	"holster",
	"pouch",
	"pack",
	"bag",
	"gear",
	"strap",
	"cloth",
	"outfit",
	"weapon",
	"gun",
}

local EYE_ATT_CANDIDATES = {
	"eyes",
	"eyes_attachment",
	"head",
}

local R_HAND_BONE_CANDIDATES = {
	"ValveBiped.Bip01_R_Hand",
	"bip_hand_R",
	"Bip01_R_Hand",
}

local WM_CLEAR_BONE_CANDIDATES = {
	"tag_sight_on",
	"tag_scope",
	"tag_reflex",
	"tag_stock_show",
}

local S = {
	camWeight = 0,
	lastCalcFrame = -10,
	lastSimFrame = -10,
	drawBody = false,
	hideVM = false,
	inWeaponCalcView = false,
	inADSHandoff = false,
	inADSSettled = false,
	adsBlend = 0,
	adsOffsetWeight = 0,
	camSyncFrame = -10,
	camOrigin = Vector(0, 0, 0),
	camAngles = Angle(0, 0, 0),
	hasEyeOff = false,
	hasLastEyeYaw = false,
	hasPushYaw = false,
	pushYaw = 0,
	crouchFrac = 0,
	smoothTorsoFwd = 0,
	smoothRefZRel = -1.5,
	smoothZNear = 2.0,
	hasBodyRef = false,
	smoothEyeOff = Vector(0, 0, 0),
	smoothHeadP = 0,
	smoothHeadY = 0,
	smoothHeadR = 0,
	headRollBase = 0,

	lastModel = "",
	lastBoneCount = 0,
	nextAttRetry = 0,
	boneRetryCount = 0,
	headBone = nil,
	neckBone = nil,
	spineBone = nil,
	rHandBone = nil,
	headSubtree = {},
	headHideMats = {},
	hasFaceMaterial = false,
	matOverrideActive = false,
	eyeAttID = nil,
	mdlScale = 1.0,
	wmLastModel = "",
	wmClearBones = {},

	hasRealHead = false,
	realHeadRelPly = Vector(0, 0, 0),
	realHeadAng = Angle(0, 0, 0),
	realHeadFrame = -10,
	hasLocalEyeAtt = false,
	localEyeAttPos = Vector(0, 0, 0),
	localEyeAttAng = Angle(0, 0, 0),

	isHeadHiddenThisPass = false,
	headBoneMutated = false,
	clipActive = false,
	savedClipState = false,
	blendActive = false,
	savedBlend = 1,
	hiddenHeadPly = nil,
	hiddenHeadBone = nil,
	hiddenNeckBone = nil,
	hiddenHeadModel = "",
	savedHeadScale = Vector(1, 1, 1),
	savedNeckScale = Vector(1, 1, 1),
	boneCallbackEnt = nil,
	boneCallbackID = nil,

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
	guardMins = Vector(0, 0, 0),
	guardMaxs = Vector(0, 0, 0),
	rayEnd = Vector(0, 0, 0),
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

local GUARD_TRACE_OUT = {}
local TRACE_GUARD = {
	start = Vector(0, 0, 0),
	endpos = Vector(0, 0, 0),
	mins = SCRATCH.guardMins,
	maxs = SCRATCH.guardMaxs,
	filter = CAM_FILTER,
	mask = MASK_SOLID,
	output = GUARD_TRACE_OUT,
}

local RAY_TRACE_OUT = {}
local TRACE_RAY = {
	start = Vector(0, 0, 0),
	endpos = SCRATCH.rayEnd,
	filter = CAM_FILTER,
	mask = MASK_SOLID,
	output = RAY_TRACE_OUT,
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
		audio.retryAt = now + C.SOUND_RETRY_COOLDOWN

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

	local needUpdate = (now - audio.lastUpdate) >= C.SOUND_UPDATE_INTERVAL
		and (math_abs(targetVol - audio.lastSentVol) > C.SOUND_VOL_DELTA
			or math_abs(pitch - audio.lastSentPitch) > C.SOUND_PITCH_DELTA)

	if not needUpdate then return end

	audio.patch:ChangeVolume(targetVol, C.SOUND_UPDATE_INTERVAL)
	audio.patch:ChangePitch(pitch, C.SOUND_UPDATE_INTERVAL)
	audio.lastUpdate = now
	audio.lastSentVol = targetVol
	audio.lastSentPitch = pitch
end

local function clearHeadMatOverrides()
	if S.clipActive then
		S.clipActive = false
		render_PopCustomClipPlane()
		render_EnableClipping(S.savedClipState)
	end
	if S.blendActive then
		S.blendActive = false
		render_SetBlend(S.savedBlend)
	end
	if not S.matOverrideActive then return end
	S.matOverrideActive = false
	local list = S.headHideMats
	for i = 1, #list do
		render_MaterialOverrideByIndex(list[i], nil)
	end
end

local function restoreHeadPass(invalidateCache)
	clearHeadMatOverrides()
	if not S.isHeadHiddenThisPass then return end
	S.isHeadHiddenThisPass = false

	local ply = S.hiddenHeadPly
	local hBone = S.hiddenHeadBone
	local nBone = S.hiddenNeckBone
	local didMutate = S.headBoneMutated
	S.headBoneMutated = false

	if didMutate and IsValid(ply) then
		local wep = ply:GetActiveWeapon()
		local isARC9 = IsValid(wep) and wep.ARC9 == true
		local boneCount = ply:GetBoneCount()
		local sameModel = ply:GetModel() == S.hiddenHeadModel
		if hBone and hBone >= 0 and hBone < boneCount then
			ply:ManipulateBoneScale(hBone, sameModel and S.savedHeadScale or VEC_ONE)
		end
		if nBone and nBone >= 0 and nBone < boneCount then
			ply:ManipulateBoneScale(nBone, sameModel and S.savedNeckScale or VEC_ONE)
		end
		if invalidateCache and sameModel and not isARC9 then
			ply:InvalidateBoneCache()
		end
	end

	S.hiddenHeadPly = nil
	S.hiddenHeadBone = nil
	S.hiddenNeckBone = nil
	S.hiddenHeadModel = ""
end

local function collapseHeadSubtree(ply)
	local subtree = S.headSubtree
	local count = #subtree
	if count == 0 then return end

	local boneCount = ply:GetBoneCount()
	local headBone = subtree[1]
	if not headBone or headBone < 0 or headBone >= boneCount then return end

	local headMat = ply:GetBoneMatrix(headBone)
	if not headMat then return end

	-- With dedicated face/neck materials hidden via MAT_HEAD_INVIS, keep Neck1 intact for a round collar.
	-- Single-atlas fallback collapses Head1 + Neck1 straight down to Spine4 so no brown neck funnel shows.
	local tuckPos = headMat:GetTranslation()
	local neckMat = S.neckBone and S.neckBone >= 0 and S.neckBone < boneCount and ply:GetBoneMatrix(S.neckBone)
	local spineMat = S.spineBone and S.spineBone >= 0 and S.spineBone < boneCount and ply:GetBoneMatrix(S.spineBone)
	if S.hasFaceMaterial then
		if neckMat and spineMat then
			local nPos = neckMat:GetTranslation()
			local sPos = spineMat:GetTranslation()
			tuckPos.x = nPos.x + (sPos.x - nPos.x) * C.NECK_TUCK_LERP
			tuckPos.y = nPos.y + (sPos.y - nPos.y) * C.NECK_TUCK_LERP
			tuckPos.z = nPos.z + (sPos.z - nPos.z) * C.NECK_TUCK_LERP
		elseif neckMat then
			tuckPos = neckMat:GetTranslation()
		elseif spineMat then
			tuckPos = spineMat:GetTranslation()
		else
			tuckPos.z = tuckPos.z - C.NECK_TUCK_FALLBACK_Z
		end
	elseif spineMat then
		tuckPos = spineMat:GetTranslation()
	elseif neckMat then
		tuckPos = neckMat:GetTranslation()
		tuckPos.z = tuckPos.z - C.NECK_TUCK_FALLBACK_Z
	else
		tuckPos.z = tuckPos.z - C.NECK_TUCK_FALLBACK_Z
	end

	for i = 1, count do
		local bone = subtree[i]
		if bone and bone >= 0 and bone < boneCount then
			local mat = i == 1 and headMat or ply:GetBoneMatrix(bone)
			if mat then
				mat:SetScale(VEC_HIDE)
				mat:SetTranslation(tuckPos)
				-- Guard against bones marked unwriteable outside SetupBones
				pcall(ply.SetBoneMatrix, ply, bone, mat)
			end
		end
	end

	if S.hiddenNeckBone and S.hiddenNeckBone >= 0 and S.hiddenNeckBone < boneCount then
		local nm = ply:GetBoneMatrix(S.hiddenNeckBone)
		if nm then
			nm:SetScale(VEC_HIDE)
			nm:SetTranslation(tuckPos)
			pcall(ply.SetBoneMatrix, ply, S.hiddenNeckBone, nm)
		end
	end
end

local function detachBoneCallback()
	if IsValid(S.boneCallbackEnt) and S.boneCallbackID then
		S.boneCallbackEnt:RemoveCallback("BuildBonePositions", S.boneCallbackID)
	end
	S.boneCallbackEnt = nil
	S.boneCallbackID = nil
end

local function ensureBoneCallback(ply)
	if S.boneCallbackEnt == ply and S.boneCallbackID then return end
	detachBoneCallback()
	if not IsValid(ply) then return end

	S.boneCallbackEnt = ply
	S.boneCallbackID = ply:AddCallback("BuildBonePositions", function(ent, numbones)
		if not numbones or numbones ~= S.lastBoneCount then return end
		if ent:GetModel() ~= S.lastModel then return end

		-- Always capture real un-collapsed Head1 pose BEFORE collapseHeadSubtree moves it to Spine4
		local hBone = S.headBone
		if hBone and hBone >= 0 and hBone < numbones then
			local realMat = ent:GetBoneMatrix(hBone)
			if realMat then
				local rScale = realMat:GetScale()
				local rPos = realMat:GetTranslation()
				local rAng = realMat:GetAngles()
				if rScale.x > 0.5 and isFiniteVector(rPos) and not rPos:IsZero() and isFiniteAngle(rAng) then
					local pPos = ent:GetPos()
					S.realHeadRelPly.x = rPos.x - pPos.x
					S.realHeadRelPly.y = rPos.y - pPos.y
					S.realHeadRelPly.z = rPos.z - pPos.z
					S.realHeadAng:Set(rAng)
					S.realHeadFrame = FrameNumber()
					S.hasRealHead = true
				end
			end
		end

		if not S.isHeadHiddenThisPass or ent ~= S.hiddenHeadPly then return end
		if ent:GetModel() ~= S.hiddenHeadModel then return end
		collapseHeadSubtree(ent)
	end)
end

local function resetDynamicState(angles, health)
	if angles then
		S.lastEyeYaw = angles.y
		S.hasLastEyeYaw = true
		S.pushYaw = angles.y
		S.hasPushYaw = true
	else
		S.hasLastEyeYaw = false
		S.hasPushYaw = false
	end

	S.drawBody = false
	S.hideVM = false
	S.inADSHandoff = false
	S.inADSSettled = false
	S.adsBlend = 0
	S.adsOffsetWeight = 0
	S.camSyncFrame = -10
	S.hasEyeOff = false
	S.crouchFrac = 0
	S.smoothTorsoFwd = 0
	S.smoothRefZRel = C.EYE_Z_FLOOR
	S.smoothZNear = CFG.znear
	S.hasBodyRef = false
	S.hasRealHead = false
	S.realHeadFrame = -10
	S.smoothEyeOff:Zero()
	S.smoothHeadP = 0
	S.smoothHeadY = 0
	S.smoothHeadR = 0
	S.headRollBase = 0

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

local function findBoneFromCandidates(ply, boneCount, candidates)
	for i = 1, #candidates do
		local id = ply:LookupBone(candidates[i])
		if id and id >= 0 and id < boneCount then
			local bname = ply:GetBoneName(id)
			if bname and bname ~= "__INVALIDBONE__" then
				return id
			end
		end
	end

	return nil
end

local function findHeadBone(ply, boneCount)
	local direct = findBoneFromCandidates(ply, boneCount, HEAD_BONE_CANDIDATES)
	if direct then return direct end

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
		if children then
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
end

local function buildHeadHideMaterials(ply)
	local out = {}
	local mats = ply:GetMaterials()
	if not mats then return out, false end

	local foundFace = false
	for i = 1, #mats do
		local m = mats[i]
		if m and m ~= "" then
			local lm = string_lower(m)
			if nameContainsAny(lm, HEAD_MAT_INCLUDE) and not nameContainsAny(lm, HEAD_MAT_EXCLUDE) then
				out[#out + 1] = i - 1
				if string_find(lm, "face", 1, true)
					or string_find(lm, "cylmap", 1, true)
					or string_find(lm, "head", 1, true)
					or string_find(lm, "neck", 1, true) then
					foundFace = true
				end
			end
		end
	end

	return out, foundFace
end

local function captureLocalEyeAtt(ply, hMat)
	if S.hasLocalEyeAtt or not S.eyeAttID or not hMat or hMat:GetScale().x <= 0.5 then return end
	local att = ply:GetAttachment(S.eyeAttID)
	if not att or not isFiniteVector(att.Pos) or not isFiniteAngle(att.Ang) then return end
	local hPos = hMat:GetTranslation()
	local hAng = hMat:GetAngles()
	if not isFiniteVector(hPos) or not isFiniteAngle(hAng) then return end
	if att.Pos:DistToSqr(hPos) >= 400 then return end
	local lp, la = WorldToLocal(att.Pos, att.Ang, hPos, hAng)
	S.localEyeAttPos:Set(lp)
	S.localEyeAttAng:Set(la)
	S.hasLocalEyeAtt = true
end

local function updateModelCache(ply, now)
	local mdl = ply:GetModel()
	local boneCount = ply:GetBoneCount()
	if not mdl or mdl == "" or mdl == "models/error.mdl" or boneCount <= 0 then
		if S.lastModel ~= "" then
			restoreHeadPass(true)
			detachBoneCallback()
			S.lastModel = ""
			S.lastBoneCount = 0
			S.headBone = nil
			S.neckBone = nil
			S.spineBone = nil
			S.rHandBone = nil
			S.headSubtree = {}
			S.headHideMats = {}
			S.hasFaceMaterial = false
			S.eyeAttID = nil
			S.hasRealHead = false
			S.realHeadFrame = -10
			S.hasLocalEyeAtt = false
		end
		return nil
	end

	if mdl == S.lastModel and boneCount == S.lastBoneCount then
		local needBoneRetry = not S.headBone or not S.neckBone or not S.spineBone or not S.rHandBone or not S.eyeAttID
		if needBoneRetry and S.boneRetryCount < C.MAX_BONE_RETRIES and now >= S.nextAttRetry then
			S.boneRetryCount = S.boneRetryCount + 1
			if not S.headBone and not S.isHeadHiddenThisPass then
				ply:SetupBones()
			end
			if not S.headBone then
				S.headBone = findHeadBone(ply, boneCount)
				if S.headBone and S.headBone >= 0 then
					S.headSubtree = {}
					buildHeadSubtree(ply, S.headBone)
				end
			end
			if not S.neckBone then
				S.neckBone = findBoneFromCandidates(ply, boneCount, NECK_BONE_CANDIDATES)
			end
			if not S.spineBone then
				S.spineBone = findBoneFromCandidates(ply, boneCount, SPINE_BONE_CANDIDATES)
			end
			if not S.rHandBone then
				S.rHandBone = findBoneFromCandidates(ply, boneCount, R_HAND_BONE_CANDIDATES)
			end
			if not S.eyeAttID then
				S.eyeAttID = findEyeAttachment(ply)
			end
			S.nextAttRetry = now + C.EYE_ATT_RETRY_INTERVAL
		end
		return S.headBone
	end

	restoreHeadPass(true)
	if not S.isHeadHiddenThisPass then
		ply:SetupBones()
	end
	S.lastModel = mdl
	S.lastBoneCount = boneCount
	S.boneRetryCount = 0
	S.headBone = findHeadBone(ply, boneCount)
	S.neckBone = findBoneFromCandidates(ply, boneCount, NECK_BONE_CANDIDATES)
	S.spineBone = findBoneFromCandidates(ply, boneCount, SPINE_BONE_CANDIDATES)
	S.rHandBone = findBoneFromCandidates(ply, boneCount, R_HAND_BONE_CANDIDATES)
	S.headSubtree = {}
	S.headHideMats, S.hasFaceMaterial = buildHeadHideMaterials(ply)
	S.eyeAttID = findEyeAttachment(ply)
	S.nextAttRetry = now + C.EYE_ATT_RETRY_INTERVAL
	S.hasRealHead = false
	S.realHeadFrame = -10
	S.hasLocalEyeAtt = false

	if S.headBone and S.headBone >= 0 then
		buildHeadSubtree(ply, S.headBone)
		if not S.isHeadHiddenThisPass then
			captureLocalEyeAtt(ply, ply:GetBoneMatrix(S.headBone))
		end
	end

	ensureBoneCallback(ply)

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
	local dirFwd = math_Clamp(net.ReadInt(8) / 127, -1, 1)
	local dirRight = math_Clamp(net.ReadInt(8) / 127, -1, 1)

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
		local severity = math_Clamp(((C.CRIT_HP + 1) - curHealth) / C.CRIT_HP, 0, 1)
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
		updateLoopSound(audio, ply, C.SOUND_HEARTBEAT_LOOP, now, audio.vol, pitch)

		return -(S.heartIntensity * 1.4 + S.heartPulse * S.heartIntensity * 2.2)
	end

	S.heartIntensity = Lerp(damp(5, dt), S.heartIntensity, 0)
	S.heartPulse = Lerp(damp(8, dt), S.heartPulse, 0)
	audio.vol = math_Approach(audio.vol, 0, dt * 2.0)
	if audio.patch then
		local pitch = 92 + S.heartIntensity * 26
		updateLoopSound(audio, ply, C.SOUND_HEARTBEAT_LOOP, now, audio.vol, pitch)
	end

	return 0
end

local function updateWindAudio(ply, now, dt, totalSpeed, underwater, noclip)
	local audio = S.windAudio
	local canPlay = CFG.wind_rush and S.camWeight > 0.1 and not underwater and not noclip
	local overThresh = canPlay
		and (totalSpeed > C.WIND_START_SPEED or (audio.vol > 0.01 and totalSpeed > C.WIND_STOP_SPEED))
	local targetVol = 0
	if overThresh then
		targetVol = math_Clamp(
			(totalSpeed - C.WIND_STOP_SPEED) / C.WIND_SPEED_SPAN,
			0,
			1
		) * C.WIND_MAX_VOL * S.camWeight
	end

	audio.vol = math_Approach(audio.vol, targetVol, dt * (overThresh and 2.2 or 3.5))
	local pitch = C.WIND_BASE_PITCH
		+ math_Clamp((totalSpeed - C.WIND_STOP_SPEED) * C.WIND_PITCH_SCALE, 0, C.WIND_MAX_PITCH_ADD)
	updateLoopSound(audio, ply, C.SOUND_WIND_LOOP, now, audio.vol, pitch)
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

local function getSafeBonePos(ply, boneId, baseEyePos)
	if not boneId or boneId < 0 or boneId >= S.lastBoneCount then return nil end
	local mat = ply:GetBoneMatrix(boneId)
	if not mat then return nil end
	local pos = mat:GetTranslation()
	if not isFiniteVector(pos) or pos:IsZero() then return nil end
	if pos:DistToSqr(baseEyePos) > C.BONE_SANITY_DIST_SQR then return nil end
	return pos
end

local function refreshWeaponClearBones(activeWep)
	if not IsValid(activeWep) or not activeWep.ARC9 or not isfunction(activeWep.GetWM) then
		return nil
	end
	local wm = activeWep:GetWM()
	if not IsValid(wm) then return nil end
	local mdl = wm:GetModel() or ""
	if mdl ~= S.wmLastModel then
		S.wmLastModel = mdl
		local list = S.wmClearBones
		for i = 1, #list do
			list[i] = nil
		end
		if mdl ~= "" then
			local count = 0
			local bcount = wm:GetBoneCount()
			for i = 1, #WM_CLEAR_BONE_CANDIDATES do
				local id = wm:LookupBone(WM_CLEAR_BONE_CANDIDATES[i])
				if id and id >= 0 and id < bcount then
					count = count + 1
					list[count] = id
				end
			end
		end
	end
	return wm
end

local function getHorPlusTangents(fov)
	local sh = ScrH()
	local aspect = sh > 0 and (ScrW() / sh) or 1.7778
	-- Source Engine CViewSetup.fov is 4:3-normalized Hor+ FOV
	local tanV = math_tan(fov * C.DEG2RAD_HALF) * C.HORPLUS_VERT_RATIO
	local tanH = tanV * math_max(aspect, 0.5)
	return tanV, tanH, math_sqrt(1 + tanH * tanH + tanV * tanV)
end

local function getValidBonePos(ent, boneId, bcount)
	if not boneId or boneId < 0 or boneId >= bcount then return nil end
	local mat = ent:GetBoneMatrix(boneId)
	if not mat then return nil end
	local pos = mat:GetTranslation()
	if not isFiniteVector(pos) or pos:IsZero() then return nil end
	return pos
end

local function isRifleHoldType(wep)
	if not IsValid(wep) then return false end
	local ht = isfunction(wep.GetHoldType) and wep:GetHoldType() or wep.HoldType
	return ht == "ar2" or ht == "smg" or ht == "shotgun" or ht == "crossbow" or ht == "rpg"
end

local function clampZNearToWeapon(ply, activeWep, origin, fov, targetZNear, dt)
	if targetZNear <= C.MIN_WALL_ZNEAR then return targetZNear end

	local mdlScale = S.mdlScale
	local minDistSqr = C.WM_SANITY_DIST_SQR * mdlScale * mdlScale
	local found = false
	local ox, oy, oz = origin.x, origin.y, origin.z

	local wm = refreshWeaponClearBones(activeWep)
	if wm then
		local list = S.wmClearBones
		local bcount = wm:GetBoneCount()
		for i = 1, #list do
			local pos = getValidBonePos(wm, list[i], bcount)
			if pos then
				local dx = pos.x - ox
				local dy = pos.y - oy
				local dz = pos.z - oz
				local dSqr = dx * dx + dy * dy + dz * dz
				if dSqr < minDistSqr then
					minDistSqr = dSqr
					found = true
				end
			end
		end
	end

	local hPos = getValidBonePos(ply, S.rHandBone, S.lastBoneCount)
	if hPos then
		local dx = hPos.x - ox
		local dy = hPos.y - oy
		local dz = hPos.z - oz
		local dSqr = dx * dx + dy * dy + dz * dz
		if dSqr < minDistSqr then
			minDistSqr = dSqr
			found = true
		end
	end

	local _, _, diagFactor = getHorPlusTangents(fov)
	local allowed = targetZNear
	if found then
		local wepAllowed = (math_sqrt(minDistSqr) - C.WM_ZNEAR_PAD) / diagFactor
		if wepAllowed < allowed then
			allowed = math_Clamp(wepAllowed, C.MIN_WALL_ZNEAR, C.MAX_ZNEAR)
		end
	end

	-- Shrink immediately to prevent 1-frame receiver clipping; expand smoothly to stop near-plane pumping
	if allowed <= S.smoothZNear or dt <= 0 then
		S.smoothZNear = allowed
	else
		S.smoothZNear = Lerp(damp(C.ZNEAR_EXPAND_RATE, dt), S.smoothZNear, allowed)
	end
	return math_Clamp(S.smoothZNear, C.MIN_WALL_ZNEAR, targetZNear)
end

local function computeHeadOffsets(ply, baseEyePos, baseEyeAng, dt)
	local rawOffX, rawOffY, rawOffZ = 0, 0, 0
	local headDeltaP, headDeltaY, rawHeadR, headFade = 0, 0, 0, 0
	local mdlScale = math_Clamp(ply:GetModelScale() or 1, C.MIN_MODEL_SCALE, C.MAX_MODEL_SCALE)

	local eyeSrcPos, eyeSrcAng
	local freshRealHead = S.hasRealHead and (FrameNumber() - S.realHeadFrame) <= 4
	if freshRealHead then
		local pPos = ply:GetPos()
		local hPos = SCRATCH.rayEnd
		hPos.x = pPos.x + S.realHeadRelPly.x
		hPos.y = pPos.y + S.realHeadRelPly.y
		hPos.z = pPos.z + S.realHeadRelPly.z
		if S.hasLocalEyeAtt then
			eyeSrcPos, eyeSrcAng = LocalToWorld(S.localEyeAttPos, S.localEyeAttAng, hPos, S.realHeadAng)
		else
			eyeSrcPos = hPos
			eyeSrcAng = S.realHeadAng
		end
	else
		local att = S.eyeAttID and ply:GetAttachment(S.eyeAttID)
		local hMat = S.headBone and S.headBone >= 0 and S.headBone < S.lastBoneCount
			and ply:GetBoneMatrix(S.headBone) or nil
		local headUncollapsed = hMat and hMat:GetScale().x > 0.5
		if headUncollapsed and att and isFiniteVector(att.Pos) and not att.Pos:IsZero() then
			eyeSrcPos = att.Pos
			eyeSrcAng = att.Ang
			captureLocalEyeAtt(ply, hMat)
		elseif headUncollapsed then
			eyeSrcPos = hMat:GetTranslation()
			eyeSrcAng = hMat:GetAngles()
		end
	end

	local hasValidEye = eyeSrcPos
		and isFiniteVector(eyeSrcPos)
		and not eyeSrcPos:IsZero()
		and eyeSrcPos:DistToSqr(baseEyePos) < C.EYE_OFFSET_MAX_DIST_SQR

	if not hasValidEye and S.hasEyeOff then
		-- Hold last valid un-collapsed eye offset instead of falling back to collapsed Spine4
		rawOffX = S.smoothEyeOff.x
		rawOffY = S.smoothEyeOff.y
		rawOffZ = S.smoothEyeOff.z
	elseif hasValidEye then
		rawOffX = eyeSrcPos.x - baseEyePos.x
		rawOffY = eyeSrcPos.y - baseEyePos.y
		rawOffZ = eyeSrcPos.z - baseEyePos.z

		if CFG.realism and isFiniteAngle(eyeSrcAng) then
			local dp = math_AngleDifference(eyeSrcAng.p, baseEyeAng.p)
			local dy = math_AngleDifference(eyeSrcAng.y, baseEyeAng.y)
			local dr = math_AngleDifference(eyeSrcAng.r, baseEyeAng.r)

			local maxDiv = math_max(math_abs(dp), math_abs(dy), math_abs(dr))
			local divFade = 1 - math_Clamp((maxDiv - C.REALISM_FADE_START_DEG) / C.REALISM_FADE_SPAN_DEG, 0, 1)
			-- Fade head orientation delta near vertical poles so looking straight down never hits gimbal jerk
			local pitchFade = 1 - math_Clamp(
				(math_abs(baseEyeAng.p) - C.REALISM_PITCH_FADE_START) / C.REALISM_PITCH_FADE_SPAN,
				0,
				1
			)
			headFade = divFade * pitchFade
			local scale = CFG.intensity
			-- High-pass filter un-faded roll BEFORE multiplying by fade so pitchFade cannot inject a roll kick
			rawHeadR = math_Clamp(dr * scale, -C.REALISM_MAX_ROLL, C.REALISM_MAX_ROLL)
			if headFade > 0 then
				-- Clamp AFTER intensity scaling so intensity = 2.0 cannot double bias off the crosshair
				headDeltaP = math_Clamp(dp * scale, -C.REALISM_MAX_PITCH, C.REALISM_MAX_PITCH) * headFade
				headDeltaY = math_Clamp(dy * scale, -C.REALISM_MAX_YAW, C.REALISM_MAX_YAW) * headFade
			end
		end
	end

	-- Always keep camera at real character eye attachment (IC2_LockVMToCamera locks VM at 0u error during ADS)
	rawOffX = math_Clamp(rawOffX, -C.EYE_OFFSET_MAX_XY * mdlScale, C.EYE_OFFSET_MAX_XY * mdlScale)
	rawOffY = math_Clamp(rawOffY, -C.EYE_OFFSET_MAX_XY * mdlScale, C.EYE_OFFSET_MAX_XY * mdlScale)
	rawOffZ = math_Clamp(rawOffZ, C.EYE_OFFSET_MIN_Z * mdlScale, C.EYE_OFFSET_MAX_Z * mdlScale)

	-- High-pass filter un-faded head roll so sustained rifle cant decays without a look-down kick
	S.headRollBase = Lerp(damp(C.ROLL_HIGHPASS_RATE, dt), S.headRollBase, rawHeadR)
	local hpHeadRoll = (rawHeadR - S.headRollBase) * headFade

	-- Smooth continuous crouch fraction (never hard-snap X/Y/Z on viewOffZ delta)
	local standZ = ply:GetViewOffset().z
	local duckZ = ply:GetViewOffsetDucked().z
	local viewOffZ = baseEyePos.z - ply:GetPos().z
	local targetCrouch
	if standZ > duckZ + 1 then
		targetCrouch = math_Clamp((standZ - viewOffZ) / (standZ - duckZ), 0, 1)
	else
		targetCrouch = ply:Crouching() and 1 or 0
	end
	if not S.hasEyeOff then
		S.crouchFrac = targetCrouch
	else
		S.crouchFrac = Lerp(damp(C.CROUCH_SMOOTH_RATE, dt), S.crouchFrac, targetCrouch)
	end

	-- Exponential mapping makes 1..20 feel visibly distinct (1 = rate 3, 10 = ~12, 20 = 60)
	local headRate = 3.0 * math_exp((CFG.smooth - 1) * 0.1577)
	local eyeRate = math_Clamp(headRate * 1.1, 4, 30)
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

	local angAlpha = damp(headRate, dt)
	S.smoothHeadP = Lerp(angAlpha, S.smoothHeadP, headDeltaP)
	S.smoothHeadY = Lerp(angAlpha, S.smoothHeadY, headDeltaY)
	S.smoothHeadR = Lerp(angAlpha, S.smoothHeadR, hpHeadRoll)

	SCRATCH.targetAng.p = baseEyeAng.p + S.smoothHeadP
	SCRATCH.targetAng.y = baseEyeAng.y + S.smoothHeadY
	SCRATCH.targetAng.r = baseEyeAng.r + S.smoothHeadR
end

local function applyBodyExclusion(ply, activeWep, baseEyePos, baseEyeAng, effFov, ox, oy, oz, dynZ, adsLerp, dt)
	-- Keep horizontal push direction aligned with aim (no drift into locker/head when turning at steep pitch)
	S.pushYaw = baseEyeAng.y
	S.hasPushYaw = true

	SCRATCH.yawAng.p = 0
	SCRATCH.yawAng.y = baseEyeAng.y
	SCRATCH.yawAng.r = 0
	local yawFwd = SCRATCH.yawAng:Forward()
	local yawRgt = SCRATCH.yawAng:Right()

	local mdlScale = math_Clamp(ply:GetModelScale() or 1, C.MIN_MODEL_SCALE, C.MAX_MODEL_SCALE)
	S.mdlScale = mdlScale

	local neckPos = getSafeBonePos(ply, S.neckBone, baseEyePos)
	local spinePos = getSafeBonePos(ply, S.spineBone, baseEyePos)
	local headPos = getSafeBonePos(ply, S.headBone, baseEyePos)

	local hasTorsoSample = neckPos ~= nil or spinePos ~= nil
	if hasTorsoSample then
		local rawTorsoFwd = 0
		if neckPos then
			local f = (neckPos.x - baseEyePos.x) * yawFwd.x + (neckPos.y - baseEyePos.y) * yawFwd.y
			if f > rawTorsoFwd then rawTorsoFwd = f end
		end
		if spinePos then
			local f = (spinePos.x - baseEyePos.x) * yawFwd.x + (spinePos.y - baseEyePos.y) * yawFwd.y
			if f > rawTorsoFwd then rawTorsoFwd = f end
		end
		rawTorsoFwd = math_Clamp(rawTorsoFwd, 0, C.TORSO_FWD_MAX * mdlScale)
		if not S.hasBodyRef then
			S.smoothTorsoFwd = rawTorsoFwd
		else
			S.smoothTorsoFwd = Lerp(damp(C.BODY_REF_SMOOTH_RATE, dt), S.smoothTorsoFwd, rawTorsoFwd)
		end
	end

	if neckPos or headPos then
		local rawRefZRel = neckPos and (neckPos.z - baseEyePos.z + C.NECK_Z_PAD * mdlScale)
			or (headPos.z - baseEyePos.z)
		rawRefZRel = math_Clamp(rawRefZRel, C.Z_FLOOR_CLAMP_MIN * mdlScale, C.Z_FLOOR_CLAMP_MAX * mdlScale)
		if not S.hasBodyRef then
			S.smoothRefZRel = rawRefZRel
		else
			S.smoothRefZRel = Lerp(damp(C.BODY_REF_SMOOTH_RATE, dt), S.smoothRefZRel, rawRefZRel)
		end
		S.hasBodyRef = true
	end

	local p = baseEyeAng.p
	local downT = smoothStep((p - C.DOWN_START_PITCH) / C.DOWN_SPAN_PITCH)
	local upT = smoothStep((-p - C.UP_START_PITCH) / C.UP_SPAN_PITCH)
	local crouchBonus = S.crouchFrac * downT * C.DOWN_CROUCH_FWD
	local noHeadHideBonus = (CFG.hide_head and S.headBone ~= nil) and 0 or C.NO_HEAD_HIDE_EXTRA_FWD
	-- Match Source Hor+ vertical half-angle (capped so fov_scale=1.40 never pushes camera out >20u)
	local tanV = math_tan(math_Clamp(effFov, 50, 130) * C.DEG2RAD_HALF) * C.HORPLUS_VERT_RATIO
	local fovPad = math_Clamp((tanV - 0.70) * C.DOWN_FOV_PAD_SCALE, 0, C.DOWN_FOV_PAD_MAX) * downT

	-- Always keep camera strictly forward of torso/neck so single-atlas hoods/gasmasks never clip the lens
	local uprightBase = math_max(C.BASE_MIN_FWD * mdlScale, S.smoothTorsoFwd + C.TORSO_FWD_PAD_UPRIGHT * mdlScale)
	local extraFwd = (downT * C.DOWN_EXTRA_FWD + upT * C.UP_EXTRA_FWD + crouchBonus + noHeadHideBonus + fovPad)
		* mdlScale
	local minFwd = uprightBase + extraFwd
	local refZ = baseEyePos.z + S.smoothRefZRel

	-- In custom ADS offset mode (ads_mode == 2), apply offsets in full aimed camera basis
	local camX, camY, camZ
	if adsLerp > 0.001 then
		local aimFwd = baseEyeAng:Forward()
		local aimRgt = baseEyeAng:Right()
		local aimUp = baseEyeAng:Up()
		local hipOx = Lerp(adsLerp, ox, 0)
		local hipOy = Lerp(adsLerp, oy, 0)
		local hipOz = Lerp(adsLerp, oz, 0)
		camX = SCRATCH.eyePos.x + SCRATCH.shakePos.x + yawFwd.x * hipOx + yawRgt.x * hipOy
			+ (aimFwd.x * CFG.ads_offset_x + aimRgt.x * CFG.ads_offset_y + aimUp.x * CFG.ads_offset_z) * adsLerp
		camY = SCRATCH.eyePos.y + SCRATCH.shakePos.y + yawFwd.y * hipOx + yawRgt.y * hipOy
			+ (aimFwd.y * CFG.ads_offset_x + aimRgt.y * CFG.ads_offset_y + aimUp.y * CFG.ads_offset_z) * adsLerp
		camZ = SCRATCH.eyePos.z + SCRATCH.shakePos.z + hipOz + dynZ
			+ (aimFwd.z * CFG.ads_offset_x + aimRgt.z * CFG.ads_offset_y + aimUp.z * CFG.ads_offset_z) * adsLerp
	else
		camX = SCRATCH.eyePos.x + SCRATCH.shakePos.x + yawFwd.x * ox + yawRgt.x * oy
		camY = SCRATCH.eyePos.y + SCRATCH.shakePos.y + yawFwd.y * ox + yawRgt.y * oy
		camZ = SCRATCH.eyePos.z + SCRATCH.shakePos.z + oz + dynZ
	end

	-- Relax body-clearance floor only during custom ADS offset mode
	local floorWeight = 1 - adsLerp
	if floorWeight > 0.001 then
		local effMinFwd = minFwd * floorWeight
		local curFwd = (camX - baseEyePos.x) * yawFwd.x + (camY - baseEyePos.y) * yawFwd.y
		if curFwd < effMinFwd then
			local push = effMinFwd - curFwd
			camX = camX + yawFwd.x * push
			camY = camY + yawFwd.y * push
		end

		local effRefZ = Lerp(floorWeight, baseEyePos.z - 8 * mdlScale, refZ)
		if camZ < effRefZ then
			camZ = effRefZ
		end
	end

	-- Deterministic zero-bone-read posture lift countering ARC9 TPIK reversed crouch offset for rifles
	if floorWeight > 0.001 and downT < 0.999 and IsValid(activeWep) and activeWep.ARC9
		and isRifleHoldType(activeWep) then
		camZ = camZ + S.crouchFrac * C.ARC9_CROUCH_LIFT_Z * (1 - downT) * floorWeight * mdlScale
	end

	SCRATCH.camPos.x = camX
	SCRATCH.camPos.y = camY
	SCRATCH.camPos.z = camZ

	-- Hard radial leash guarantees the camera can never fly away from the player
	local dx = SCRATCH.camPos.x - baseEyePos.x
	local dy = SCRATCH.camPos.y - baseEyePos.y
	local dz = SCRATCH.camPos.z - baseEyePos.z
	local distSqr = dx * dx + dy * dy + dz * dz
	local maxDist = C.MAX_CAM_DIST * mdlScale
	if distSqr > (maxDist * maxDist) then
		local inv = maxDist / math_sqrt(distSqr)
		SCRATCH.camPos.x = baseEyePos.x + dx * inv
		SCRATCH.camPos.y = baseEyePos.y + dy * inv
		SCRATCH.camPos.z = baseEyePos.z + dz * inv
	end

	if not isFiniteVector(SCRATCH.camPos) then
		SCRATCH.camPos:Set(baseEyePos)
	end
end

local function clearCameraFilter()
	CAM_FILTER[1] = nil
	CAM_FILTER[2] = nil
	CAM_FILTER[3] = nil
end

local function clampCameraToWorld(ply, activeWep, baseEyePos, noclip, blend)
	if noclip or blend == 0 then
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

	if CAM_TRACE_OUT.StartSolid then
		-- Try a zero-radius line trace from eye before falling back to waist height
		TRACE_RAY.start:Set(baseEyePos)
		SCRATCH.rayEnd:Set(SCRATCH.camPos)
		util_TraceLine(TRACE_RAY)
		if not RAY_TRACE_OUT.StartSolid then
			clearCameraFilter()
			return (RAY_TRACE_OUT.Hit and isFiniteVector(RAY_TRACE_OUT.HitPos))
				and RAY_TRACE_OUT.HitPos or SCRATCH.camPos
		end

		-- Retry from hull center (always inside open space when player is pressed into a corner)
		local pPos = ply:GetPos()
		TRACE_CAM.start.x = pPos.x
		TRACE_CAM.start.y = pPos.y
		TRACE_CAM.start.z = pPos.z + (ply:Crouching() and 18 or 32)
		TRACE_CAM.endpos:Set(SCRATCH.camPos)
		util_TraceHull(TRACE_CAM)
		clearCameraFilter()
		if not CAM_TRACE_OUT.StartSolid then
			return (CAM_TRACE_OUT.Hit and isFiniteVector(CAM_TRACE_OUT.HitPos))
				and CAM_TRACE_OUT.HitPos or SCRATCH.camPos
		end
		return baseEyePos
	end

	clearCameraFilter()
	if CAM_TRACE_OUT.Hit and isFiniteVector(CAM_TRACE_OUT.HitPos) then
		return CAM_TRACE_OUT.HitPos
	end

	return SCRATCH.camPos
end

local function clampZNearToWorld(ply, activeWep, origin, angles, fov, targetZNear)
	local tanV, tanH, diagFactor = getHorPlusTangents(fov)
	local reach = targetZNear + C.WALL_ZNEAR_PAD
	local guardR = reach * diagFactor

	local heldEnt = nil
	if IsValid(activeWep) and isfunction(activeWep.GetCarrying) then
		local ok, res = pcall(activeWep.GetCarrying, activeWep)
		if ok and IsValid(res) then heldEnt = res end
	end
	packCameraFilter(ply, activeWep, heldEnt)

	-- Fast broadphase: 0 narrowphase rays in open space
	SCRATCH.guardMins.x = -guardR
	SCRATCH.guardMins.y = -guardR
	SCRATCH.guardMins.z = -guardR
	SCRATCH.guardMaxs.x = guardR
	SCRATCH.guardMaxs.y = guardR
	SCRATCH.guardMaxs.z = guardR
	TRACE_GUARD.start:Set(origin)
	TRACE_GUARD.endpos:Set(origin)
	util_TraceHull(TRACE_GUARD)

	if not GUARD_TRACE_OUT.StartSolid then
		clearCameraFilter()
		return targetZNear
	end

	-- Narrowphase: center + 4 corners + 4 edge midpoints (9 rays) with normal-scaled clearance
	local fwd = angles:Forward()
	local rgt = angles:Right()
	local up = angles:Up()
	local safeZNear = targetZNear
	TRACE_RAY.start:Set(origin)

	local ox, oy, oz = origin.x, origin.y, origin.z
	local fx, fy, fz = fwd.x, fwd.y, fwd.z
	local rx, ry, rz = rgt.x * tanH, rgt.y * tanH, rgt.z * tanH
	local ux, uy, uz = up.x * tanV, up.y * tanV, up.z * tanV

	for i = 1, 9 do
		local sx = RAY_SX[i]
		local sy = RAY_SY[i]
		SCRATCH.rayEnd.x = ox + (fx + rx * sx + ux * sy) * reach
		SCRATCH.rayEnd.y = oy + (fy + ry * sx + uy * sy) * reach
		SCRATCH.rayEnd.z = oz + (fz + rz * sx + uz * sy) * reach
		util_TraceLine(TRACE_RAY)
		if RAY_TRACE_OUT.StartSolid then
			safeZNear = C.MIN_WALL_ZNEAR
			break
		elseif RAY_TRACE_OUT.Hit then
			local n = RAY_TRACE_OUT.HitNormal
			local cosA = math_abs(n.x * fx + n.y * fy + n.z * fz)
			local effPad = math_Clamp(C.WALL_ZNEAR_PAD / math_max(cosA, 0.35), C.WALL_ZNEAR_PAD, 1.0)
			local allowed = RAY_TRACE_OUT.Fraction * reach - effPad
			if allowed < safeZNear then
				safeZNear = allowed
			end
		end
	end

	clearCameraFilter()
	local clamped = math_Clamp(safeZNear, C.MIN_WALL_ZNEAR, C.MAX_ZNEAR)
	return isFiniteNumber(clamped) and clamped or C.MIN_WALL_ZNEAR
end

local function stepProceduralEffects(ply, vel, plyPos, baseEyeAng, now, dt, noclip, underwater)
	local speed2D = vel:Length2D()
	local totalSpeed = vel:Length()
	local onGround = ply:OnGround()
	local intensity = CFG.intensity

	if CFG.roll_lean then
		if dt > 0 then
			local yawDelta = math_Clamp(math_AngleDifference(baseEyeAng.y, S.lastEyeYaw), -25, 25)
			local turnTarget = math_Clamp(-(yawDelta / dt) * 0.012, -3.5, 3.5)
			S.currentTurnRoll = Lerp(damp(12, dt), S.currentTurnRoll, turnTarget)
		end
		local strafeSpeed = vel:Dot(ply:GetRight())
		local strafeTarget = math_Clamp(strafeSpeed * 0.01, -2.8, 2.8)
		S.currentStrafeRoll = Lerp(damp(10, dt), S.currentStrafeRoll, strafeTarget)
	else
		S.currentTurnRoll = 0
		S.currentStrafeRoll = 0
	end
	S.lastEyeYaw = baseEyeAng.y

	if CFG.landing_dip and not noclip and not underwater then
		if onGround and not S.wasOnGround and S.lastVelZ < C.LANDING_MIN_VEL_Z then
			local impact = math_Clamp(-S.lastVelZ, -C.LANDING_MIN_VEL_Z, C.LANDING_MAX_VEL_Z)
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

	local teleported = S.hasVelSample and plyPos:DistToSqr(S.lastPlyPos) > C.MAX_TELEPORT_DIST_SQR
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

		if dt > 0 and not teleported then
			SCRATCH.accel.x = (S.smoothVel.x - S.lastSmoothVel.x) / dt
			SCRATCH.accel.y = (S.smoothVel.y - S.lastSmoothVel.y) / dt
			SCRATCH.accel.z = 0
			local fwdAccel = SCRATCH.accel:Dot(ply:GetForward())
			local gTarget = math_Clamp(-fwdAccel * 0.0028, -2.2, 2.2) * intensity
			S.currentGforcePitch = Lerp(damp(8, dt), S.currentGforcePitch, gTarget)
		end
		S.lastSmoothVel:Set(S.smoothVel)
	else
		S.currentGforcePitch = 0
		S.hasVelSample = false
	end

	if CFG.footstep_bob then
		local movingOnGround = onGround and not noclip and speed2D > C.BOB_MIN_SPEED
		local targetBobWeight = movingOnGround and math_Clamp(speed2D / C.BOB_FULL_SPEED, 0, 1) or 0
		S.bobWeight = Lerp(damp(10, dt), S.bobWeight, targetBobWeight)
		if S.bobWeight > 0.005 then
			local stepRate = math_Clamp(speed2D * 0.032, 4.5, 12.5)
			S.footstepPhase = (S.footstepPhase + dt * stepRate) % (math_pi * 200)
		end
	else
		S.bobWeight = 0
	end

	if CFG.speed_fov then
		local fovTarget = totalSpeed > C.SPEED_FOV_START
			and math_Clamp((totalSpeed - C.SPEED_FOV_START) / C.SPEED_FOV_SPAN, 0, C.SPEED_FOV_MAX) * intensity
			or 0
		S.currentSpeedFOV = Lerp(damp(6, dt), S.currentSpeedFOV, fovTarget)
	else
		S.currentSpeedFOV = 0
	end

	local curHealth = ply:Health()
	if CFG.flinch then
		if curHealth < S.lastHealth
			and S.lastHealth > 0
			and (now - S.lastNetFlinchTime) > C.FLINCH_FALLBACK_SUPPRESS then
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

	if CFG.saccades and speed2D < C.SACCADE_MAX_SPEED and onGround then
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

	local heartActive = CFG.heartbeat and curHealth > 0 and curHealth <= C.CRIT_HP
	local heartPulseFOV = updateHeartbeatAudio(ply, now, dt, heartActive, curHealth) * intensity
	updateWindAudio(ply, now, dt, totalSpeed, underwater, noclip)
	return heartPulseFOV
end

local function hardStopCamera(angles, health)
	if S.camWeight == 0
		and not S.isHeadHiddenThisPass
		and not S.windAudio.patch
		and not S.heartAudio.patch
		and S.lastCalcFrame < 0 then
		return
	end
	S.camWeight = 0
	S.lastCalcFrame = -10
	S.lastSimFrame = -10
	S.drawBody = false
	S.hideVM = false
	S.inADSHandoff = false
	S.inADSSettled = false
	S.adsBlend = 0
	S.camSyncFrame = -10
	restoreHeadPass(true)
	stopAllSounds()
	resetDynamicState(angles, health)
end

hook.Add("CalcView", "IC2_CalcView", function(ply, origin, angles, fov)
	if S.inWeaponCalcView or ply ~= LocalPlayer() or not IsValid(ply) then return end
	if render_GetRenderTarget() ~= nil then return end
	if ARC9 and (ARC9.RTScopeRender or ARC9.PresetCam or ARC9.OverDraw) then return end

	if not ply:Alive() then
		hardStopCamera(angles, 0)
		return
	end

	local curFrame = FrameNumber()
	local isNewSimFrame = curFrame ~= S.lastSimFrame
	local wasStale = (curFrame - S.lastCalcFrame) > 2
	if not isNewSimFrame and not wasStale and S.camSyncFrame == curFrame then
		return VIEW_DATA
	end

	local rawDt = FrameTime()
	local dt = rawDt > 0 and math_Clamp(rawDt, C.RAW_DT_MIN, C.SIM_DT_MAX) or 0
	local now = CurTime()

	local canImmerse, isAiming, aimProgress, instantExit = getImmerseState(ply)
	if instantExit then
		hardStopCamera(angles, ply:Health())
		return
	end

	local adsWantsVM = CFG.ads_mode == 0 and SV_CVARS.ads.cvar:GetBool()
	local rawAdsT = 0
	if adsWantsVM then
		if aimProgress ~= nil then
			rawAdsT = aimProgress
		else
			rawAdsT = isAiming and 1 or 0
		end
	end

	if isNewSimFrame then
		S.lastSimFrame = curFrame

		local target = canImmerse and 1 or 0
		if adsWantsVM and (isAiming or rawAdsT > C.ADS_VM_HANDOFF_THRESHOLD) then
			target = 1
		end
		S.camWeight = math_Approach(S.camWeight, target, dt * CFG.transition)

		if adsWantsVM and aimProgress ~= nil then
			S.adsBlend = rawAdsT
		else
			S.adsBlend = math_Approach(S.adsBlend, rawAdsT, dt * math_max(CFG.transition * 2.5, C.ADS_BINARY_RATE))
		end

		if CFG.ads_mode == 2 and isAiming then
			if aimProgress ~= nil then
				S.adsOffsetWeight = smoothStep(aimProgress)
			else
				S.adsOffsetWeight = math_Approach(S.adsOffsetWeight, 1, dt * CFG.transition)
			end
		else
			S.adsOffsetWeight = math_Approach(S.adsOffsetWeight, 0, dt * CFG.transition)
		end
	end

	updateModelCache(ply, now)

	if not canImmerse and S.camWeight < 0.002 then
		hardStopCamera(angles, ply:Health())
		return
	end

	local inADSHandoff = adsWantsVM and S.adsBlend > C.ADS_VM_HANDOFF_THRESHOLD
	if adsWantsVM and S.adsBlend >= 0.999 then
		-- Fully settled in native ADS: zero discontinuity yield to ARC9/weapon CalcView
		S.drawBody = false
		S.hideVM = false
		S.inADSHandoff = true
		S.inADSSettled = true
		S.camSyncFrame = -10
		S.lastCalcFrame = curFrame
		restoreHeadPass(true)
		stopAllSounds()
		return
	end
	S.inADSSettled = false
	S.inADSHandoff = inADSHandoff

	S.lastCalcFrame = curFrame
	if wasStale then
		S.hasLastEyeYaw = false
		S.hasPushYaw = false
		S.hasEyeOff = false
		S.hasBodyRef = false
		S.hasVelSample = false
		S.smoothZNear = CFG.znear
	end

	local activeWep = ply:GetActiveWeapon()
	local vmanipActive = isVManipActive()
	local isARC9 = IsValid(activeWep) and activeWep.ARC9 == true

	-- Only decay stale ARC9 scope magnification once per frame when truly out of ADS
	local trulyOutOfADS = not isAiming and (aimProgress == nil or aimProgress <= C.ADS_VM_HANDOFF_THRESHOLD)
	if isNewSimFrame
		and isARC9
		and trulyOutOfADS
		and isFiniteNumber(activeWep.SmoothedMagnification)
		and activeWep.SmoothedMagnification ~= 1 then
		activeWep.SmoothedMagnification = Lerp(damp(25, dt), activeWep.SmoothedMagnification, 1)
		if math_abs(activeWep.SmoothedMagnification - 1) < 0.001 then
			activeWep.SmoothedMagnification = 1
		end
	end

	local baseOrigin, baseAngles, baseFov = applyWeaponCalcView(ply, activeWep, origin, angles, fov)
	local baseEyePos = ply:EyePos()
	local baseEyeAng = ply:EyeAngles()
	local punchAng = ply:GetViewPunchAngles()

	local shakeAngP = math_Clamp(
		math_AngleDifference(baseAngles.p, baseEyeAng.p + punchAng.p),
		-C.MAX_SHAKE_ANG, C.MAX_SHAKE_ANG
	)
	local shakeAngY = math_Clamp(
		math_AngleDifference(baseAngles.y, baseEyeAng.y + punchAng.y),
		-C.MAX_SHAKE_ANG, C.MAX_SHAKE_ANG
	)
	local shakeAngR = math_Clamp(
		math_AngleDifference(baseAngles.r, baseEyeAng.r + punchAng.r),
		-C.MAX_SHAKE_ANG, C.MAX_SHAKE_ANG
	)

	if not S.hasLastEyeYaw then
		S.lastEyeYaw = baseEyeAng.y
		S.hasLastEyeYaw = true
	end

	-- Sync non-ARC9 bones only (never rebuild/wipe ARC9 TPIK arm bones inside CalcView)
	if isNewSimFrame and not isARC9 and not S.isHeadHiddenThisPass and S.headBone then
		ply:SetupBones()
	end

	local blend = smoothStep(S.camWeight)
	local adsT = adsWantsVM and smoothStep(S.adsBlend) or 0
	local optW = blend * (1 - adsT)

	computeHeadOffsets(ply, baseEyePos, baseEyeAng, dt)

	local noclip = ply:GetMoveType() == MOVETYPE_NOCLIP
	local intensity = CFG.intensity
	local heartPulseFOV = 0
	if isNewSimFrame and dt > 0 then
		heartPulseFOV = stepProceduralEffects(
			ply, ply:GetVelocity(), ply:GetPos(), baseEyeAng, now, dt,
			noclip, ply:WaterLevel() >= 3
		)
	else
		local curHealth = ply:Health()
		if CFG.heartbeat and curHealth > 0 and curHealth <= C.CRIT_HP then
			heartPulseFOV = -(S.heartIntensity * 1.4 + S.heartPulse * S.heartIntensity * 2.2) * intensity
		end
	end

	local totalLeanRoll = CFG.roll_lean and (S.currentTurnRoll + S.currentStrafeRoll) * intensity or 0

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

	SCRATCH.shakePos.x = baseOrigin.x - baseEyePos.x
	SCRATCH.shakePos.y = baseOrigin.y - baseEyePos.y
	SCRATCH.shakePos.z = baseOrigin.z - baseEyePos.z
	if SCRATCH.shakePos:LengthSqr() > C.MAX_SHAKE_DIST_SQR then
		SCRATCH.shakePos:Normalize()
		SCRATCH.shakePos:Mul(C.MAX_SHAKE_DIST)
	end

	local adsLerp = smoothStep(S.adsOffsetWeight)
	local dynZ = -S.landingDip + breathZ - bobZ

	local effFovScale = Lerp(optW, 1.0, CFG.fov_scale)
	applyBodyExclusion(
		ply, activeWep, baseEyePos, baseEyeAng, baseFov * effFovScale,
		CFG.offset_x, CFG.offset_y, CFG.offset_z, dynZ, adsLerp, dt
	)
	local hitPos = clampCameraToWorld(ply, activeWep, baseEyePos, noclip, optW)

	lerpVectorInPlace(VIEW_DATA.origin, optW, baseOrigin, hitPos)
	if not isFiniteVector(VIEW_DATA.origin) then
		VIEW_DATA.origin:Set(baseEyePos)
	elseif not noclip and optW > 0 and optW < 1 then
		-- Prevent weapon CalcView shake/recoil in baseOrigin from poking through oblique walls mid-blend
		SCRATCH.camPos:Set(VIEW_DATA.origin)
		local finalHit = clampCameraToWorld(ply, activeWep, baseEyePos, false, 1)
		VIEW_DATA.origin:Set(finalHit)
	end

	-- Keep camera always active (never auto-disable near walls/corners); head hiding stays on
	local canShowBody = not vmanipActive and not inADSHandoff and S.camWeight > 0.05
	S.drawBody = canShowBody
	S.hideVM = CFG.hide_viewmodel and canShowBody or false

	SCRATCH.desiredAng.p = SCRATCH.targetAng.p + punchAng.p + shakeAngP
	SCRATCH.desiredAng.y = SCRATCH.targetAng.y + punchAng.y + shakeAngY
	SCRATCH.desiredAng.r = SCRATCH.targetAng.r + punchAng.r + shakeAngR
	lerpAngleInPlace(VIEW_DATA.angles, optW, baseAngles, SCRATCH.desiredAng)

	local flinchAmt = S.flinchIntensity * intensity
	local flinchP = math_Clamp(S.flinchPitch * flinchAmt, -C.MAX_FLINCH_PITCH, C.MAX_FLINCH_PITCH)
	local flinchY = math_Clamp(S.flinchYaw * flinchAmt, -C.MAX_FLINCH_YAW, C.MAX_FLINCH_YAW)
	local flinchR = math_Clamp(S.flinchRoll * flinchAmt, -C.MAX_FLINCH_ROLL, C.MAX_FLINCH_ROLL)
	local procPitch = math_Clamp(
		breathPitch + S.currentGforcePitch + S.saccadePitch,
		-C.MAX_PROC_PITCH, C.MAX_PROC_PITCH
	)
	local procRoll = math_Clamp(totalLeanRoll + breathRoll, -C.MAX_PROC_ROLL, C.MAX_PROC_ROLL)
	VIEW_DATA.angles.p = VIEW_DATA.angles.p + (procPitch + flinchP) * optW
	VIEW_DATA.angles.y = VIEW_DATA.angles.y + (bobYaw + flinchY + S.saccadeYaw) * optW
	VIEW_DATA.angles.r = VIEW_DATA.angles.r + (procRoll + flinchR) * optW
	VIEW_DATA.angles:Normalize()
	VIEW_DATA.angles.p = math_Clamp(VIEW_DATA.angles.p, -89, 89)
	if not isFiniteAngle(VIEW_DATA.angles) then
		VIEW_DATA.angles:Set(baseEyeAng)
	end

	local rawFov = (baseFov + (S.currentSpeedFOV + heartPulseFOV) * optW) * effFovScale
	VIEW_DATA.fov = isFiniteNumber(rawFov) and math_Clamp(rawFov, 1, 130) or baseFov
	local targetZNear = math_Clamp(Lerp(optW, 3.0, CFG.znear), C.MIN_WALL_ZNEAR, C.MAX_ZNEAR)
	if not noclip then
		targetZNear = clampZNearToWorld(ply, activeWep, VIEW_DATA.origin, VIEW_DATA.angles, VIEW_DATA.fov, targetZNear)
	end
	if S.drawBody then
		targetZNear = clampZNearToWeapon(ply, activeWep, VIEW_DATA.origin, VIEW_DATA.fov, targetZNear, dt)
	end
	VIEW_DATA.znear = isFiniteNumber(targetZNear) and targetZNear or 2.0
	VIEW_DATA.drawviewer = S.drawBody

	S.camOrigin:Set(VIEW_DATA.origin)
	S.camAngles:Set(VIEW_DATA.angles)
	S.camSyncFrame = curFrame

	return VIEW_DATA
end)

local function applyLookDownClipPlane(ply)
	if VIEW_DATA.angles.p <= C.COLLAR_CLIP_START_PITCH then return end
	local sPos = getValidBonePos(ply, S.spineBone, S.lastBoneCount)
	if not sPos then return end

	local planeZ = sPos.z
	local nPos = getValidBonePos(ply, S.neckBone, S.lastBoneCount)
	if nPos and nPos.z > sPos.z then
		planeZ = sPos.z + (nPos.z - sPos.z) * C.COLLAR_CLIP_NECK_BLEND
	end

	-- Fade body out only if camera is literally pressed inside the chest against a wall
	if VIEW_DATA.angles.p > C.TORSO_PROX_FADE_PITCH then
		local dx = VIEW_DATA.origin.x - sPos.x
		local dy = VIEW_DATA.origin.y - sPos.y
		local d2D = math_sqrt(dx * dx + dy * dy)
		if d2D < C.TORSO_PROX_FADE_MAX and VIEW_DATA.origin.z <= planeZ + 6 then
			local alpha = smoothStep(
				(d2D - C.TORSO_PROX_FADE_MIN) / (C.TORSO_PROX_FADE_MAX - C.TORSO_PROX_FADE_MIN)
			)
			if alpha < 0.08 then
				alpha = 0
			end
			S.savedBlend = render_GetBlend()
			S.blendActive = true
			render_SetBlend(S.savedBlend * alpha)
		end
	end

	S.savedClipState = render_EnableClipping(true)
	render_PushCustomClipPlane(CLIP_DOWN, -planeZ)
	S.clipActive = true
end

hook.Add("PrePlayerDraw", "IC2_HideHeadPre", function(ply, flags)
	if ply ~= LocalPlayer() or S.isHeadHiddenThisPass then return end
	if not isActiveThisFrame() or not S.drawBody or not CFG.hide_head then return end
	if not S.headBone or S.headBone < 0 then return end
	if bit_band(flags or 0, C.STUDIO_SHADOW_FLAG) ~= 0 then return end
	if bit_band(flags or 0, C.STUDIO_SSAO_FLAG) ~= 0 then return end
	if render_GetRenderTarget() ~= nil then return end
	if ARC9 and (ARC9.RTScopeRender or ARC9.PresetCam or ARC9.OverDraw) then return end
	if ply:GetModel() ~= S.lastModel or ply:GetBoneCount() ~= S.lastBoneCount then return end
	if S.headBone >= S.lastBoneCount then return end

	S.isHeadHiddenThisPass = true
	S.hiddenHeadPly = ply
	S.hiddenHeadBone = S.headBone
	S.hiddenHeadModel = S.lastModel
	S.hiddenNeckBone = nil
	S.headBoneMutated = false

	-- Hide dedicated face/neck/eye/mouth/glasses submaterials with zero bone mutation
	local matList = S.headHideMats
	if #matList > 0 then
		S.matOverrideActive = true
		for i = 1, #matList do
			render_MaterialOverrideByIndex(matList[i], MAT_HEAD_INVIS)
		end
	end

	-- Looking down (or jumping / nose-to-wall): clip hollow collar/chest rim horizontally above arms
	applyLookDownClipPlane(ply)

	-- Always attach BuildBonePositions so head geometry attached to material [0] also collapses cleanly
	ensureBoneCallback(ply)
	local wep = ply:GetActiveWeapon()
	local isARC9 = IsValid(wep) and wep.ARC9 == true

	-- On ARC9 frames, let ARC9_TPIK trigger SetupBones() with BuildBonePositions (zero ManipulateBoneScale thrash)
	if isARC9 then
		if not S.hasFaceMaterial and S.neckBone and S.neckBone >= 0 and S.neckBone < S.lastBoneCount then
			S.hiddenNeckBone = S.neckBone
		end
		return
	end

	-- Non-ARC9 path: scale head (and neck on single-atlas models) and invalidate bone cache once
	S.savedHeadScale:Set(ply:GetManipulateBoneScale(S.headBone))
	S.headBoneMutated = true
	if not S.hasFaceMaterial and S.neckBone and S.neckBone >= 0 and S.neckBone < S.lastBoneCount then
		S.savedNeckScale:Set(ply:GetManipulateBoneScale(S.neckBone))
		S.hiddenNeckBone = S.neckBone
		ply:ManipulateBoneScale(S.neckBone, VEC_HIDE)
	end
	ply:ManipulateBoneScale(S.headBone, VEC_HIDE)
	ply:InvalidateBoneCache()
end)

hook.Remove("ARC9_TPIK_PostSolve", "IC2_HideHeadAfterTPIK")

hook.Add("PostPlayerDraw", "IC2_HideHeadPost", function(ply, flags)
	if render_GetRenderTarget() ~= nil then return end
	if bit_band(flags or 0, C.STUDIO_SHADOW_FLAG) ~= 0 then return end
	if bit_band(flags or 0, C.STUDIO_SSAO_FLAG) ~= 0 then return end
	if S.isHeadHiddenThisPass and ply == S.hiddenHeadPly then
		local wep = ply:GetActiveWeapon()
		restoreHeadPass(not (IsValid(wep) and wep.ARC9))
	end
end)

hook.Add("PostDrawOpaqueRenderables", "IC2_HideHeadSafety3D", function()
	if S.isHeadHiddenThisPass and render_GetRenderTarget() == nil then
		restoreHeadPass(true)
	end
end)

hook.Add("PostDrawTranslucentRenderables", "IC2_HideHeadSafetyTranslucent", function()
	if S.isHeadHiddenThisPass and render_GetRenderTarget() == nil then
		restoreHeadPass(true)
	end
end)

hook.Add("PostRender", "IC2_HideHeadSafetyFrame", function()
	if S.isHeadHiddenThisPass then
		restoreHeadPass(true)
	end
end)

-- Lock 1st-person viewmodels in-place to IC2's rendered camera (returns nil so SWEP/ARC9/leaning_roll all run)
hook.Add("CalcViewModelView", "IC2_LockVMToCamera", function(_, vm, oldPos, oldAng, pos, ang)
	if not IsValid(vm) or vm:GetOwner() ~= LocalPlayer() then return end
	if S.hideVM or S.inADSSettled or S.camSyncFrame ~= FrameNumber() then return end
	if render_GetRenderTarget() ~= nil then return end
	if ARC9 and (ARC9.RTScopeRender or ARC9.PresetCam or ARC9.OverDraw) then return end
	if not isFiniteVector(S.camOrigin) or not isFiniteAngle(S.camAngles) then return end

	local bobPos, bobAng = WorldToLocal(pos, ang, oldPos, oldAng)
	local newPos, newAng = LocalToWorld(bobPos, bobAng, S.camOrigin, S.camAngles)
	oldPos:Set(S.camOrigin)
	oldAng:Set(S.camAngles)
	pos:Set(newPos)
	ang:Set(newAng)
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
	local stale = (FrameNumber() - S.lastCalcFrame) > C.WATCHDOG_STALE_FRAMES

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

local function cleanupCameraAll()
	restoreHeadPass(true)
	detachBoneCallback()
	stopAllSounds()
end
I.CameraCleanup = cleanupCameraAll

hook.Add("ShutDown", "IC2_ShutDown", cleanupCameraAll)
hook.Add("OnReloaded", "IC2_OnReloaded", cleanupCameraAll)
