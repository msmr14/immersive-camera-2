local I = IC2._I
local BOUNDS = I.BOUNDS
local NET = I.NET
local SV_CVAR_BY_NAME = I.SV_CVAR_BY_NAME
local SV_CVAR_TYPES = I.SV_CVAR_TYPES

local math_Clamp = math.Clamp
local math_Round = math.Round
local math_huge = math.huge
local tonumber = tonumber
local tostring = tostring

local CL_DEFAULTS = {
	cl_immersive_cam_realism = "1",
	cl_immersive_cam_smooth = "15",
	cl_immersive_cam_transition = "4",
	cl_immersive_cam_fov_scale = "1.0",
	cl_immersive_cam_offset_x = "0",
	cl_immersive_cam_offset_y = "0",
	cl_immersive_cam_offset_z = "0",
	cl_immersive_cam_draw_dot = "1",
	cl_immersive_cam_dot_size = "3",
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

-- Saved locally, userinfo = false to avoid unnecessary client-to-server replication
local CL_CVARS = {
	realism = CreateClientConVar(
		"cl_immersive_cam_realism", CL_DEFAULTS.cl_immersive_cam_realism, true, false,
		"Full Realism: apply subtle head bone orientation delta"
	),
	smooth = CreateClientConVar(
		"cl_immersive_cam_smooth", CL_DEFAULTS.cl_immersive_cam_smooth, true, false,
		"Camera smoothing rate", BOUNDS.smooth_min, BOUNDS.smooth_max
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
		"Camera forward/backward offset", BOUNDS.offset_min, BOUNDS.offset_max
	),
	offset_y = CreateClientConVar(
		"cl_immersive_cam_offset_y", CL_DEFAULTS.cl_immersive_cam_offset_y, true, false,
		"Camera left/right offset", BOUNDS.offset_min, BOUNDS.offset_max
	),
	offset_z = CreateClientConVar(
		"cl_immersive_cam_offset_z", CL_DEFAULTS.cl_immersive_cam_offset_z, true, false,
		"Camera up/down offset", BOUNDS.offset_min, BOUNDS.offset_max
	),
	draw_dot = CreateClientConVar(
		"cl_immersive_cam_draw_dot", CL_DEFAULTS.cl_immersive_cam_draw_dot, true, false,
		"Draw center crosshair dot"
	),
	dot_size = CreateClientConVar(
		"cl_immersive_cam_dot_size", CL_DEFAULTS.cl_immersive_cam_dot_size, true, false,
		"Center crosshair dot size in pixels", BOUNDS.dot_size_min, BOUNDS.dot_size_max
	),
	znear = CreateClientConVar(
		"cl_immersive_cam_znear", CL_DEFAULTS.cl_immersive_cam_znear, true, false,
		"Camera near clip plane (ZNear)", BOUNDS.znear_min, BOUNDS.znear_max
	),
	hide_head = CreateClientConVar(
		"cl_immersive_cam_hide_head", CL_DEFAULTS.cl_immersive_cam_hide_head, true, false,
		"Hide head bone in first-person render pass"
	),
	hide_viewmodel = CreateClientConVar(
		"cl_immersive_cam_hide_viewmodel", CL_DEFAULTS.cl_immersive_cam_hide_viewmodel, true, false,
		"Hide first-person weapon viewmodel while immersed"
	),
	roll_lean = CreateClientConVar(
		"cl_immersive_cam_roll_lean", CL_DEFAULTS.cl_immersive_cam_roll_lean, true, false,
		"Roll and tilt camera into turns and strafing"
	),
	landing_dip = CreateClientConVar(
		"cl_immersive_cam_landing_dip", CL_DEFAULTS.cl_immersive_cam_landing_dip, true, false,
		"Camera dips down absorbing shock on landing"
	),
	breathing = CreateClientConVar(
		"cl_immersive_cam_breathing", CL_DEFAULTS.cl_immersive_cam_breathing, true, false,
		"Organic breathing idle sway"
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
		"Dynamic sprint speed FOV expansion"
	),
	flinch = CreateClientConVar(
		"cl_immersive_cam_flinch", CL_DEFAULTS.cl_immersive_cam_flinch, true, false,
		"Directional camera flinch when taking damage"
	),
	saccades = CreateClientConVar(
		"cl_immersive_cam_saccades", CL_DEFAULTS.cl_immersive_cam_saccades, true, false,
		"Organic micro eye saccades while resting"
	),
	heartbeat = CreateClientConVar(
		"cl_immersive_cam_heartbeat", CL_DEFAULTS.cl_immersive_cam_heartbeat, true, false,
		"Tunnel vision, vignette, and heartbeat pulse at low health"
	),
	wind_rush = CreateClientConVar(
		"cl_immersive_cam_wind_rush", CL_DEFAULTS.cl_immersive_cam_wind_rush, true, false,
		"Dynamic atmospheric wind rushing sound at high speeds or falling"
	),
}

local CFG = {}
local isResetting = false
local lastSyncedFlinch = nil

I.CL_DEFAULTS = CL_DEFAULTS
I.CL_CVARS = CL_CVARS
I.CFG = CFG

local function refreshClientConfig(force)
	if isResetting and not force then return end

	CFG.realism = CL_CVARS.realism:GetBool()
	CFG.smooth = math_Clamp(CL_CVARS.smooth:GetFloat(), BOUNDS.smooth_min, BOUNDS.smooth_max)
	CFG.transition = math_Clamp(CL_CVARS.transition:GetFloat(), BOUNDS.transition_min, BOUNDS.transition_max)
	CFG.fov_scale = math_Clamp(CL_CVARS.fov_scale:GetFloat(), BOUNDS.fov_scale_min, BOUNDS.fov_scale_max)
	CFG.offset_x = math_Clamp(CL_CVARS.offset_x:GetFloat(), BOUNDS.offset_min, BOUNDS.offset_max)
	CFG.offset_y = math_Clamp(CL_CVARS.offset_y:GetFloat(), BOUNDS.offset_min, BOUNDS.offset_max)
	CFG.offset_z = math_Clamp(CL_CVARS.offset_z:GetFloat(), BOUNDS.offset_min, BOUNDS.offset_max)
	CFG.draw_dot = CL_CVARS.draw_dot:GetBool()
	CFG.dot_size = math_Clamp(CL_CVARS.dot_size:GetInt(), BOUNDS.dot_size_min, BOUNDS.dot_size_max)
	CFG.znear = math_Clamp(CL_CVARS.znear:GetFloat(), BOUNDS.znear_min, BOUNDS.znear_max)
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

local function syncFlinchSub(force)
	local enabled = CL_CVARS.flinch:GetBool()
	if not force and lastSyncedFlinch == enabled then return end
	lastSyncedFlinch = enabled

	net.Start(NET.SET_FLINCH_SUB)
		net.WriteBool(enabled)
	net.SendToServer()
end

function I.RefreshClientConfig()
	refreshClientConfig(false)
end

function I.ResetClientConfigBatch()
	isResetting = true

	for cvarName, defaultVal in pairs(CL_DEFAULTS) do
		RunConsoleCommand(cvarName, defaultVal)
	end

	CFG.realism = true
	CFG.smooth = 15
	CFG.transition = 4
	CFG.fov_scale = 1.0
	CFG.offset_x = 0
	CFG.offset_y = 0
	CFG.offset_z = 0
	CFG.draw_dot = true
	CFG.dot_size = 3
	CFG.znear = 2.0
	CFG.hide_head = true
	CFG.hide_viewmodel = true
	CFG.roll_lean = false
	CFG.landing_dip = true
	CFG.breathing = false
	CFG.gforce = false
	CFG.footstep_bob = false
	CFG.speed_fov = false
	CFG.flinch = false
	CFG.saccades = false
	CFG.heartbeat = false
	CFG.wind_rush = false

	timer.Create("IC2_ResetClientConfigBatch", 0.05, 1, function()
		isResetting = false
		refreshClientConfig(true)
		syncFlinchSub(false)
	end)
end

function I.SendServerConVar(cvarName, value)
	local spec = SV_CVAR_BY_NAME[cvarName]
	if not spec then return end

	local valType = SV_CVAR_TYPES[spec.type]
	if valType == nil then return end

	if valType == SV_CVAR_TYPES.bool then
		local boolVal = value == true or value == 1 or value == "1"
		if game.SinglePlayer() then
			RunConsoleCommand(spec.name, boolVal and "1" or "0")
		else
			net.Start(NET.SET_SV_CVAR)
				net.WriteString(spec.name)
				net.WriteUInt(valType, 2)
				net.WriteBool(boolVal)
			net.SendToServer()
		end

		return
	end

	local numVal = tonumber(value)
	if not numVal or numVal ~= numVal or numVal == math_huge or numVal == -math_huge then
		return
	end

	if spec.min ~= nil and spec.max ~= nil then
		numVal = math_Clamp(numVal, spec.min, spec.max)
	end

	if valType == SV_CVAR_TYPES.int then
		numVal = math_Round(numVal)
		if game.SinglePlayer() then
			RunConsoleCommand(spec.name, tostring(numVal))
		else
			net.Start(NET.SET_SV_CVAR)
				net.WriteString(spec.name)
				net.WriteUInt(valType, 2)
				net.WriteInt(numVal, 32)
			net.SendToServer()
		end
	elseif valType == SV_CVAR_TYPES.float then
		if game.SinglePlayer() then
			RunConsoleCommand(spec.name, tostring(numVal))
		else
			net.Start(NET.SET_SV_CVAR)
				net.WriteString(spec.name)
				net.WriteUInt(valType, 2)
				net.WriteFloat(numVal)
			net.SendToServer()
		end
	end
end

refreshClientConfig(true)

for _, cvar in pairs(CL_CVARS) do
	cvars.AddChangeCallback(cvar:GetName(), I.RefreshClientConfig, "IC2_CfgSync")
end

cvars.AddChangeCallback("cl_immersive_cam_flinch", function()
	if isResetting then return end
	syncFlinchSub(false)
end, "IC2_FlinchSubSync")

hook.Add("InitPostEntity", "IC2_FlinchSubInit", function()
	if CL_CVARS.flinch:GetBool() then
		syncFlinchSub(true)
	else
		lastSyncedFlinch = false
	end
end)
