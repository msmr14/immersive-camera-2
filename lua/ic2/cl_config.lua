local I = IC2._I
local BOUNDS = I.BOUNDS
local NET = I.NET
local SV_CVAR_BY_NAME = I.SV_CVAR_BY_NAME
local SV_CVAR_TYPES = I.SV_CVAR_TYPES
local isFiniteNumber = I.IsFiniteNumber

local math_Clamp = math.Clamp
local math_Round = math.Round
local tonumber = tonumber
local tostring = tostring
local istable = istable
local isstring = isstring
local pairs = pairs

local BLACKLIST_PATH = "ic2/blacklist.json"

local CL_DEFAULTS = {
	cl_immersive_cam_enable = "1",
	cl_immersive_cam_ads_mode = "0",
	cl_immersive_cam_ads_offset_x = "0",
	cl_immersive_cam_ads_offset_y = "0",
	cl_immersive_cam_ads_offset_z = "0",
	cl_immersive_cam_realism = "1",
	cl_immersive_cam_intensity = "1.0",
	cl_immersive_cam_smooth = "12",
	cl_immersive_cam_transition = "6",
	cl_immersive_cam_fov_scale = "1.0",
	cl_immersive_cam_offset_x = "0",
	cl_immersive_cam_offset_y = "0",
	cl_immersive_cam_offset_z = "0",
	cl_immersive_cam_draw_dot = "1",
	cl_immersive_cam_dot_size = "3",
	cl_immersive_cam_dot_style = "0",
	cl_immersive_cam_muzzle_aim = "0",
	cl_immersive_cam_crosshair_3d = "0",
	cl_immersive_cam_pitch_limit = "1",
	cl_immersive_cam_znear = "2.0",
	cl_immersive_cam_hide_head = "1",
	cl_immersive_cam_hide_viewmodel = "1",
	cl_immersive_cam_roll_lean = "0",
	cl_immersive_cam_landing_dip = "1",
	cl_immersive_cam_breathing = "0",
	cl_immersive_cam_gforce = "0",
	cl_immersive_cam_footstep_bob = "0",
	cl_immersive_cam_speed_fov = "0",
	cl_immersive_cam_flinch = "0",
	cl_immersive_cam_saccades = "0",
	cl_immersive_cam_heartbeat = "0",
	cl_immersive_cam_wind_rush = "0",
}

local CL_PRESETS = {
	comfort = {
		realism = "0",
		intensity = "0",
		smooth = "18",
		transition = "8",
		roll_lean = "0",
		landing_dip = "0",
		breathing = "0",
		gforce = "0",
		footstep_bob = "0",
		speed_fov = "0",
		flinch = "0",
		saccades = "0",
		heartbeat = "0",
		wind_rush = "0",
	},
	tactical = {
		realism = "1",
		intensity = "0.75",
		smooth = "14",
		transition = "7",
		roll_lean = "0",
		landing_dip = "1",
		breathing = "1",
		gforce = "0",
		footstep_bob = "1",
		speed_fov = "0",
		flinch = "1",
		saccades = "0",
		heartbeat = "1",
		wind_rush = "0",
	},
	bodycam = {
		realism = "1",
		intensity = "1.0",
		smooth = "12",
		transition = "5",
		roll_lean = "1",
		landing_dip = "1",
		breathing = "1",
		gforce = "1",
		footstep_bob = "1",
		speed_fov = "1",
		flinch = "1",
		saccades = "1",
		heartbeat = "1",
		wind_rush = "1",
	},
}

-- Saved locally; userinfo = false avoids unnecessary client-to-server replication
local CL_CVARS = {
	enable = CreateClientConVar(
		"cl_immersive_cam_enable", CL_DEFAULTS.cl_immersive_cam_enable, true, false,
		"Enable or disable Immersive Camera 2 locally"
	),
	ads_mode = CreateClientConVar(
		"cl_immersive_cam_ads_mode", CL_DEFAULTS.cl_immersive_cam_ads_mode, true, false,
		"ADS mode (0 = Server default, 1 = Keep immersive, 2 = Custom ADS offset)",
		BOUNDS.ads_mode_min, BOUNDS.ads_mode_max
	),
	ads_offset_x = CreateClientConVar(
		"cl_immersive_cam_ads_offset_x", CL_DEFAULTS.cl_immersive_cam_ads_offset_x, true, false,
		"ADS camera forward/backward offset", BOUNDS.ads_offset_min, BOUNDS.ads_offset_max
	),
	ads_offset_y = CreateClientConVar(
		"cl_immersive_cam_ads_offset_y", CL_DEFAULTS.cl_immersive_cam_ads_offset_y, true, false,
		"ADS camera left/right offset", BOUNDS.ads_offset_min, BOUNDS.ads_offset_max
	),
	ads_offset_z = CreateClientConVar(
		"cl_immersive_cam_ads_offset_z", CL_DEFAULTS.cl_immersive_cam_ads_offset_z, true, false,
		"ADS camera up/down offset", BOUNDS.ads_offset_min, BOUNDS.ads_offset_max
	),
	realism = CreateClientConVar(
		"cl_immersive_cam_realism", CL_DEFAULTS.cl_immersive_cam_realism, true, false,
		"Apply filtered head bone orientation delta"
	),
	intensity = CreateClientConVar(
		"cl_immersive_cam_intensity", CL_DEFAULTS.cl_immersive_cam_intensity, true, false,
		"Master multiplier for procedural camera motion",
		BOUNDS.intensity_min, BOUNDS.intensity_max
	),
	smooth = CreateClientConVar(
		"cl_immersive_cam_smooth", CL_DEFAULTS.cl_immersive_cam_smooth, true, false,
		"Head tracking smoothing rate", BOUNDS.smooth_min, BOUNDS.smooth_max
	),
	transition = CreateClientConVar(
		"cl_immersive_cam_transition", CL_DEFAULTS.cl_immersive_cam_transition, true, false,
		"Camera blend transition speed", BOUNDS.transition_min, BOUNDS.transition_max
	),
	fov_scale = CreateClientConVar(
		"cl_immersive_cam_fov_scale", CL_DEFAULTS.cl_immersive_cam_fov_scale, true, false,
		"Camera FOV multiplier scale", BOUNDS.fov_scale_min, BOUNDS.fov_scale_max
	),
	offset_x = CreateClientConVar(
		"cl_immersive_cam_offset_x", CL_DEFAULTS.cl_immersive_cam_offset_x, true, false,
		"Camera forward offset (0..8u)", BOUNDS.offset_x_min, BOUNDS.offset_x_max
	),
	offset_y = CreateClientConVar(
		"cl_immersive_cam_offset_y", CL_DEFAULTS.cl_immersive_cam_offset_y, true, false,
		"Camera left/right offset", BOUNDS.offset_min, BOUNDS.offset_max
	),
	offset_z = CreateClientConVar(
		"cl_immersive_cam_offset_z", CL_DEFAULTS.cl_immersive_cam_offset_z, true, false,
		"Camera up/down offset (-1..6u)", BOUNDS.offset_z_min, BOUNDS.offset_z_max
	),
	draw_dot = CreateClientConVar(
		"cl_immersive_cam_draw_dot", CL_DEFAULTS.cl_immersive_cam_draw_dot, true, false,
		"Draw center aiming dot"
	),
	dot_size = CreateClientConVar(
		"cl_immersive_cam_dot_size", CL_DEFAULTS.cl_immersive_cam_dot_size, true, false,
		"Aiming dot size in pixels", BOUNDS.dot_size_min, BOUNDS.dot_size_max
	),
	dot_style = CreateClientConVar(
		"cl_immersive_cam_dot_style", CL_DEFAULTS.cl_immersive_cam_dot_style, true, false,
		"Aiming dot color (0 = White, 1 = Green, 2 = Amber, 3 = Cyan, 4 = Red)",
		BOUNDS.dot_style_min, BOUNDS.dot_style_max
	),
	muzzle_aim = CreateClientConVar(
		"cl_immersive_cam_muzzle_aim", CL_DEFAULTS.cl_immersive_cam_muzzle_aim, true, false,
		"Redirect bullets and aiming dot along the weapon muzzle (when server allows)"
	),
	crosshair_3d = CreateClientConVar(
		"cl_immersive_cam_crosshair_3d", CL_DEFAULTS.cl_immersive_cam_crosshair_3d, true, false,
		"Draw surface-aligned 3D2D crosshair at the muzzle impact point"
	),
	pitch_limit = CreateClientConVar(
		"cl_immersive_cam_pitch_limit", CL_DEFAULTS.cl_immersive_cam_pitch_limit, true, false,
		"Clamp vertical look angle to +-75 degrees (prevents staring straight into hollow collar/back)"
	),
	znear = CreateClientConVar(
		"cl_immersive_cam_znear", CL_DEFAULTS.cl_immersive_cam_znear, true, false,
		"Camera near clip plane (raise to clip chest, lower for close hands)",
		BOUNDS.znear_min, BOUNDS.znear_max
	),
	hide_head = CreateClientConVar(
		"cl_immersive_cam_hide_head", CL_DEFAULTS.cl_immersive_cam_hide_head, true, false,
		"Hide head subtree in first-person render pass"
	),
	hide_viewmodel = CreateClientConVar(
		"cl_immersive_cam_hide_viewmodel", CL_DEFAULTS.cl_immersive_cam_hide_viewmodel, true, false,
		"Hide first-person weapon viewmodel while immersed"
	),
	roll_lean = CreateClientConVar(
		"cl_immersive_cam_roll_lean", CL_DEFAULTS.cl_immersive_cam_roll_lean, true, false,
		"Roll camera into turns and strafing"
	),
	landing_dip = CreateClientConVar(
		"cl_immersive_cam_landing_dip", CL_DEFAULTS.cl_immersive_cam_landing_dip, true, false,
		"Camera dips down absorbing shock on landing"
	),
	breathing = CreateClientConVar(
		"cl_immersive_cam_breathing", CL_DEFAULTS.cl_immersive_cam_breathing, true, false,
		"Breathing camera sway (stronger while standing still)"
	),
	gforce = CreateClientConVar(
		"cl_immersive_cam_gforce", CL_DEFAULTS.cl_immersive_cam_gforce, true, false,
		"Neck inertia pitch on acceleration and braking"
	),
	footstep_bob = CreateClientConVar(
		"cl_immersive_cam_footstep_bob", CL_DEFAULTS.cl_immersive_cam_footstep_bob, true, false,
		"Footstep cadence motion bob"
	),
	speed_fov = CreateClientConVar(
		"cl_immersive_cam_speed_fov", CL_DEFAULTS.cl_immersive_cam_speed_fov, true, false,
		"Dynamic sprint and fall FOV expansion"
	),
	flinch = CreateClientConVar(
		"cl_immersive_cam_flinch", CL_DEFAULTS.cl_immersive_cam_flinch, true, false,
		"Directional camera flinch when taking damage"
	),
	saccades = CreateClientConVar(
		"cl_immersive_cam_saccades", CL_DEFAULTS.cl_immersive_cam_saccades, true, false,
		"Micro eye shifts at low movement speeds"
	),
	heartbeat = CreateClientConVar(
		"cl_immersive_cam_heartbeat", CL_DEFAULTS.cl_immersive_cam_heartbeat, true, false,
		"Vignette and heartbeat pulse at 25 HP or lower"
	),
	wind_rush = CreateClientConVar(
		"cl_immersive_cam_wind_rush", CL_DEFAULTS.cl_immersive_cam_wind_rush, true, false,
		"Dynamic wind rushing sound at high speeds or falling"
	),
}

local CFG = {}
local userBlacklist = {}
local isBatching = false
local lastSyncedFlinch = nil
local nextFlinchSyncAt = 0
local pendingFlinchTimer = "IC2_FlinchSubFlush"
local lastSyncedMuzzle = nil
local nextMuzzleSyncAt = 0
local pendingMuzzleTimer = "IC2_MuzzleSubFlush"
local pendingMuzzleForce = false
local svSendQueue = {}
local nextSvSendAt = 0
local pendingSvTimer = "IC2_SvSendFlush"
local table_remove = table.remove
local MAX_BLACKLIST_BYTES = 262144
local MAX_CLASS_LEN = 128

local function isValidWeaponClass(class)
	return isstring(class) and #class > 0 and #class <= MAX_CLASS_LEN and not string.find(class, "[%c%s]")
end

I.CL_DEFAULTS = CL_DEFAULTS
I.CFG = CFG

local function loadUserBlacklist()
	userBlacklist = {}
	if not file.Exists(BLACKLIST_PATH, "DATA") then return end
	local fsize = file.Size(BLACKLIST_PATH, "DATA")
	if not fsize or fsize <= 0 or fsize > MAX_BLACKLIST_BYTES then return end

	local raw = file.Read(BLACKLIST_PATH, "DATA")
	if not raw or raw == "" then return end

	local parsed = util.JSONToTable(raw)
	if not istable(parsed) then return end

	for class, enabled in pairs(parsed) do
		if isValidWeaponClass(class) and enabled == true then
			userBlacklist[class] = true
		end
	end
end

local function saveUserBlacklist()
	if not file.IsDir("ic2", "DATA") then
		file.CreateDir("ic2")
	end

	file.Write(BLACKLIST_PATH, util.TableToJSON(userBlacklist, true) or "{}")
end

function I.IsWeaponUserBlacklisted(class)
	return isstring(class) and userBlacklist[class] == true
end

function I.SetWeaponBlacklisted(class, blocked)
	if not isValidWeaponClass(class) then return false end

	userBlacklist[class] = blocked and true or nil
	saveUserBlacklist()

	return userBlacklist[class] == true
end

function I.ToggleWeaponBlacklist(class)
	if not isValidWeaponClass(class) then return false end

	return I.SetWeaponBlacklisted(class, not userBlacklist[class])
end

function IC2.BlacklistWeapon(class, blocked)
	if not isValidWeaponClass(class) then return false end
	if blocked == nil then
		return I.ToggleWeaponBlacklist(class)
	end

	return I.SetWeaponBlacklisted(class, tobool(blocked))
end

function IC2.IsWeaponBlacklisted(class)
	return I.IsWeaponUserBlacklisted(class)
end

local function readClampedFloat(cvar, minVal, maxVal, fallback, writeBack)
	local raw = cvar:GetFloat()
	local val = isFiniteNumber(raw) and math_Clamp(raw, minVal, maxVal) or fallback
	if writeBack and (not isFiniteNumber(raw) or raw ~= val) then
		cvar:SetFloat(val)
	end
	return val
end

local function readClampedInt(cvar, minVal, maxVal, fallback, writeBack)
	local raw = cvar:GetInt()
	local val = isFiniteNumber(raw) and math_Clamp(raw, minVal, maxVal) or fallback
	if writeBack and (not isFiniteNumber(raw) or raw ~= val) then
		cvar:SetInt(val)
	end
	return val
end

local function refreshClientConfig(force, writeBack)
	if isBatching and not force then return end

	CFG.enable = CL_CVARS.enable:GetBool()
	CFG.ads_mode = readClampedInt(CL_CVARS.ads_mode, BOUNDS.ads_mode_min, BOUNDS.ads_mode_max, 0, writeBack)
	CFG.ads_offset_x = readClampedFloat(
		CL_CVARS.ads_offset_x, BOUNDS.ads_offset_min, BOUNDS.ads_offset_max, 0, writeBack
	)
	CFG.ads_offset_y = readClampedFloat(
		CL_CVARS.ads_offset_y, BOUNDS.ads_offset_min, BOUNDS.ads_offset_max, 0, writeBack
	)
	CFG.ads_offset_z = readClampedFloat(
		CL_CVARS.ads_offset_z, BOUNDS.ads_offset_min, BOUNDS.ads_offset_max, 0, writeBack
	)
	CFG.realism = CL_CVARS.realism:GetBool()
	CFG.intensity = readClampedFloat(
		CL_CVARS.intensity, BOUNDS.intensity_min, BOUNDS.intensity_max, 1.0, writeBack
	)
	CFG.smooth = readClampedFloat(CL_CVARS.smooth, BOUNDS.smooth_min, BOUNDS.smooth_max, 12, writeBack)
	CFG.transition = readClampedFloat(
		CL_CVARS.transition, BOUNDS.transition_min, BOUNDS.transition_max, 6, writeBack
	)
	CFG.fov_scale = readClampedFloat(
		CL_CVARS.fov_scale, BOUNDS.fov_scale_min, BOUNDS.fov_scale_max, 1.0, writeBack
	)
	CFG.offset_x = readClampedFloat(CL_CVARS.offset_x, BOUNDS.offset_x_min, BOUNDS.offset_x_max, 0, writeBack)
	CFG.offset_y = readClampedFloat(CL_CVARS.offset_y, BOUNDS.offset_min, BOUNDS.offset_max, 0, writeBack)
	CFG.offset_z = readClampedFloat(CL_CVARS.offset_z, BOUNDS.offset_z_min, BOUNDS.offset_z_max, 0, writeBack)
	CFG.draw_dot = CL_CVARS.draw_dot:GetBool()
	CFG.dot_size = readClampedInt(CL_CVARS.dot_size, BOUNDS.dot_size_min, BOUNDS.dot_size_max, 3, writeBack)
	CFG.dot_style = readClampedInt(CL_CVARS.dot_style, BOUNDS.dot_style_min, BOUNDS.dot_style_max, 0, writeBack)
	CFG.muzzle_aim = CL_CVARS.muzzle_aim:GetBool()
	CFG.crosshair_3d = CL_CVARS.crosshair_3d:GetBool()
	CFG.pitch_limit = CL_CVARS.pitch_limit:GetBool()
	CFG.znear = readClampedFloat(CL_CVARS.znear, BOUNDS.znear_min, BOUNDS.znear_max, 2.0, writeBack)
	CFG.hide_head = CL_CVARS.hide_head:GetBool()
	CFG.hide_viewmodel = CL_CVARS.hide_viewmodel:GetBool()

	CFG.roll_lean = CL_CVARS.roll_lean:GetBool()
	CFG.landing_dip = CL_CVARS.landing_dip:GetBool()
	CFG.breathing = CL_CVARS.breathing:GetBool()
	CFG.gforce = CL_CVARS.gforce:GetBool()
	CFG.footstep_bob = CL_CVARS.footstep_bob:GetBool()
	CFG.speed_fov = CL_CVARS.speed_fov:GetBool()
	CFG.flinch = CL_CVARS.flinch:GetBool()
	CFG.saccades = CL_CVARS.saccades:GetBool()
	CFG.heartbeat = CL_CVARS.heartbeat:GetBool()
	CFG.wind_rush = CL_CVARS.wind_rush:GetBool()
end

local function flushFlinchSub(force)
	if not IsValid(LocalPlayer()) then return end

	local enabled = CL_CVARS.enable:GetBool() and CL_CVARS.flinch:GetBool()
	if not force and lastSyncedFlinch == enabled then return end
	lastSyncedFlinch = enabled
	nextFlinchSyncAt = CurTime() + 0.3

	net.Start(NET.SET_FLINCH_SUB)
		net.WriteBool(enabled)
	net.SendToServer()
end

local function syncFlinchSub(force)
	local now = CurTime()
	if force and now >= nextFlinchSyncAt then
		timer.Remove(pendingFlinchTimer)
		flushFlinchSub(true)
		return
	end

	local delay = math.max(0.3, nextFlinchSyncAt - now)
	timer.Create(pendingFlinchTimer, delay, 1, function()
		flushFlinchSub(force)
	end)
end

local function flushMuzzleAimSub(force)
	if not IsValid(LocalPlayer()) then return end

	local useForce = force or pendingMuzzleForce
	pendingMuzzleForce = false
	local enabled = CL_CVARS.enable:GetBool() and CL_CVARS.muzzle_aim:GetBool()
	if not useForce and lastSyncedMuzzle == enabled then return end
	lastSyncedMuzzle = enabled
	nextMuzzleSyncAt = CurTime() + 0.3

	net.Start(NET.SET_MUZZLE_AIM_SUB)
		net.WriteBool(enabled)
	net.SendToServer()
end

local function syncMuzzleAimSub(force)
	pendingMuzzleForce = pendingMuzzleForce or force
	local now = CurTime()
	if pendingMuzzleForce and now >= nextMuzzleSyncAt then
		timer.Remove(pendingMuzzleTimer)
		flushMuzzleAimSub(true)
		return
	end

	local delay = math.max(0.3, nextMuzzleSyncAt - now)
	timer.Create(pendingMuzzleTimer, delay, 1, function()
		flushMuzzleAimSub(false)
	end)
end

function I.ResetClientConfigBatch()
	isBatching = true

	for _, cvar in pairs(CL_CVARS) do
		cvar:Revert()
	end

	isBatching = false
	refreshClientConfig(true)
	syncFlinchSub(false)
	syncMuzzleAimSub(false)
end

function I.ApplyClientPreset(presetKey)
	local preset = CL_PRESETS[presetKey]
	if not preset then return false end

	isBatching = true
	for key, strVal in pairs(preset) do
		local cvar = CL_CVARS[key]
		if cvar then
			cvar:SetString(strVal)
		end
	end
	isBatching = false

	refreshClientConfig(true)
	syncFlinchSub(false)
	syncMuzzleAimSub(false)

	return true
end

local function dispatchServerConVar(spec, valType, normalized)
	if game.SinglePlayer() then
		if valType == SV_CVAR_TYPES.bool then
			RunConsoleCommand(spec.name, normalized and "1" or "0")
		else
			RunConsoleCommand(spec.name, tostring(normalized))
		end
		return
	end

	net.Start(NET.SET_SV_CVAR)
		net.WriteString(spec.name)
		net.WriteUInt(valType, 2)
		if valType == SV_CVAR_TYPES.bool then
			net.WriteBool(normalized)
		elseif valType == SV_CVAR_TYPES.int then
			net.WriteInt(normalized, 32)
		elseif valType == SV_CVAR_TYPES.float then
			net.WriteFloat(normalized)
		end
	net.SendToServer()
end

local function flushSvSendQueue()
	if #svSendQueue == 0 then return end
	local item = table_remove(svSendQueue, 1)
	nextSvSendAt = CurTime() + 0.08
	dispatchServerConVar(item.spec, item.valType, item.normalized)
	if #svSendQueue > 0 then
		timer.Create(pendingSvTimer, 0.08, 1, flushSvSendQueue)
	end
end

function I.SendServerConVar(cvarName, value)
	local spec = SV_CVAR_BY_NAME[cvarName]
	if not spec then return end

	local valType = SV_CVAR_TYPES[spec.type]
	if valType == nil then return end

	local normalized
	if valType == SV_CVAR_TYPES.bool then
		normalized = value == true or value == 1 or value == "1"
	else
		local numVal = tonumber(value)
		if not isFiniteNumber(numVal) then return end
		if spec.min ~= nil and spec.max ~= nil then
			numVal = math_Clamp(numVal, spec.min, spec.max)
		end
		normalized = valType == SV_CVAR_TYPES.int and math_Round(numVal) or numVal
	end

	-- Global FIFO queue spaced above server CFG_COOLDOWN (0.05s) so bulk resets never drop ConVars
	local now = CurTime()
	if #svSendQueue == 0 and now >= nextSvSendAt then
		nextSvSendAt = now + 0.08
		dispatchServerConVar(spec, valType, normalized)
		return
	end

	for i = 1, #svSendQueue do
		if svSendQueue[i].spec.name == spec.name then
			svSendQueue[i].normalized = normalized
			return
		end
	end
	svSendQueue[#svSendQueue + 1] = {
		spec = spec,
		valType = valType,
		normalized = normalized,
	}
	if not timer.Exists(pendingSvTimer) then
		timer.Create(pendingSvTimer, math.max(0.08, nextSvSendAt - now), 1, flushSvSendQueue)
	end
end

hook.Add("ShutDown", "IC2_CfgTimersCleanup", function()
	timer.Remove(pendingFlinchTimer)
	timer.Remove(pendingMuzzleTimer)
	timer.Remove(pendingSvTimer)
	svSendQueue = {}
end)

loadUserBlacklist()
isBatching = true
refreshClientConfig(true, true)
isBatching = false

for _, cvar in pairs(CL_CVARS) do
	cvars.AddChangeCallback(cvar:GetName(), function()
		refreshClientConfig(false)
	end, "IC2_CfgSync")
end

cvars.AddChangeCallback("cl_immersive_cam_flinch", function()
	if isBatching then return end
	syncFlinchSub(false)
end, "IC2_FlinchSubSync")

cvars.AddChangeCallback("cl_immersive_cam_enable", function()
	if isBatching then return end
	syncFlinchSub(false)
	syncMuzzleAimSub(false)
end, "IC2_FlinchEnableSync")

cvars.AddChangeCallback("cl_immersive_cam_muzzle_aim", function()
	if isBatching then return end
	syncMuzzleAimSub(false)
end, "IC2_MuzzleSubSync")

hook.Add("InitPostEntity", "IC2_FlinchSubInit", function()
	syncFlinchSub(true)
	syncMuzzleAimSub(true)
end)

hook.Add("OnReloaded", "IC2_FlinchSubReload", function()
	if IsValid(LocalPlayer()) then
		syncFlinchSub(true)
		syncMuzzleAimSub(true)
	end
end)

net.Receive(NET.FLINCH_RESYNC, function()
	timer.Simple(math.Rand(0.1, 1.5), function()
		syncFlinchSub(true)
		syncMuzzleAimSub(true)
	end)
end)

concommand.Add("ic2_toggle", function()
	local nextVal = not CL_CVARS.enable:GetBool()
	CL_CVARS.enable:SetBool(nextVal)
	refreshClientConfig(true)
	print("[IC2] Local camera:", nextVal and "enabled" or "disabled")
end, nil, "Toggle Immersive Camera 2 locally")
