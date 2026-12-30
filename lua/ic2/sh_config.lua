IC2 = IC2 or {}
IC2.Version = "3.2.0"
IC2._I = IC2._I or {}

local I = IC2._I
local math_huge = math.huge

I.CRITICAL_HEALTH_THRESHOLD = 25

I.BOUNDS = {
	offset_min = -8,
	offset_max = 8,
	offset_x_min = 0,
	offset_x_max = 8,
	offset_z_min = -1,
	offset_z_max = 6,
	ads_offset_min = -12,
	ads_offset_max = 12,
	ads_mode_min = 0,
	ads_mode_max = 2,
	fov_scale_min = 0.70,
	fov_scale_max = 1.40,
	znear_min = 1.0,
	znear_max = 3.5,
	smooth_min = 1,
	smooth_max = 20,
	transition_min = 1,
	transition_max = 15,
	intensity_min = 0,
	intensity_max = 2.0,
	dot_size_min = 1,
	dot_size_max = 10,
	dot_style_min = 0,
	dot_style_max = 4,
	hands_max_mass_min = 10,
	hands_max_mass_max = 500,
	hands_loadout_min = 0,
	hands_loadout_max = 2,
	muzzle_aim_min = 0,
	muzzle_aim_max = 2,
	muzzle_ads_min = 0,
	muzzle_ads_max = 1,
}

I.NET = {
	FLINCH = "IC2_DamageFlinch",
	SET_SV_CVAR = "IC2_SetServerConVar",
	SET_FLINCH_SUB = "IC2_SetFlinchSub",
	SET_MUZZLE_AIM_SUB = "IC2_SetMuzzleAimSub",
	FLINCH_RESYNC = "IC2_FlinchResync",
}

I.SV_CVAR_TYPES = {
	bool = 0,
	int = 1,
	float = 2,
}

function I.IsFiniteNumber(val)
	return isnumber(val) and val == val and val ~= math_huge and val ~= -math_huge
end

function I.IsPlayerInExternalVehicle(ply)
	if not IsValid(ply) then return false end
	if ply:InVehicle() then return true end
	if isfunction(ply.GetDrivingEntity) and IsValid(ply:GetDrivingEntity()) then return true end
	if IsValid(ply:GetNWEntity("GlideVehicle")) then return true end
	if isfunction(ply.lvsGetVehicle) and IsValid(ply:lvsGetVehicle()) then return true end
	if isfunction(ply.lfsGetPlane) and IsValid(ply:lfsGetPlane()) then return true end
	if isfunction(ply.GetSimfphys) and IsValid(ply:GetSimfphys()) then return true end

	return false
end

function I.IsBasicAdmin(ply)
	if not IsValid(ply) then return false end
	if game.SinglePlayer() then return true end

	return ply:IsSuperAdmin() or ply:IsListenServerHost()
end

local camiRegistered = false
local function registerCAMIPrivilege()
	if camiRegistered then return end
	if not CAMI or not isfunction(CAMI.RegisterPrivilege) then return end

	camiRegistered = true
	CAMI.RegisterPrivilege({
		Name = "IC2_Config",
		MinAccess = "superadmin",
		Description = "Modify Immersive Camera 2 server settings",
	})
end

registerCAMIPrivilege()
hook.Add("Initialize", "IC2_RegisterCAMIPrivilege", registerCAMIPrivilege)
hook.Add("PostGamemodeLoaded", "IC2_RegisterCAMIPrivilegePost", registerCAMIPrivilege)

function I.CheckAdminAccess(ply, callback)
	if I.IsBasicAdmin(ply) then
		callback(true)
		return
	end

	if IsValid(ply) and CAMI and isfunction(CAMI.PlayerHasAccess) then
		CAMI.PlayerHasAccess(ply, "IC2_Config", function(hasAccess)
			callback(hasAccess == true and IsValid(ply))
		end)
		return
	end

	callback(false)
end

-- Synchronous UI hint check only; authoritative check uses I.CheckAdminAccess
function I.IsAdminForConfig(ply)
	return I.IsBasicAdmin(ply)
end

local SV_FLAGS_NOTIFY = SERVER and {FCVAR_REPLICATED, FCVAR_ARCHIVE, FCVAR_NOTIFY} or {FCVAR_REPLICATED}
local SV_FLAGS_QUIET = SERVER and {FCVAR_REPLICATED, FCVAR_ARCHIVE} or {FCVAR_REPLICATED}

local SV_CVAR_DEFS = {
	{
		key = "enable",
		name = "sv_immersive_cam_2",
		type = "bool",
		default = "1",
		notify = true,
		help = "Enable or disable Immersive Camera 2 globally",
	},
	{
		key = "ads",
		name = "sv_immersive_cam_ads",
		type = "bool",
		default = "1",
		notify = true,
		help = "Disable immersive camera when aiming down sights",
	},
	{
		key = "hands_only",
		name = "sv_immersive_cam_hands_only",
		type = "bool",
		default = "0",
		notify = true,
		help = "Only enable immersive camera when holding hands or fists",
	},
	{
		key = "hands_max_mass",
		name = "sv_ic2_hands_max_mass",
		type = "float",
		min = I.BOUNDS.hands_max_mass_min,
		max = I.BOUNDS.hands_max_mass_max,
		default = "150",
		notify = false,
		help = "Max prop mass (kg) for IC2 Hands (ragdolls allow 1.6x)",
	},
	{
		key = "hands_loadout",
		name = "sv_ic2_hands_loadout",
		type = "int",
		min = I.BOUNDS.hands_loadout_min,
		max = I.BOUNDS.hands_loadout_max,
		default = "1",
		notify = true,
		help = "Auto-give IC2 Hands on spawn (0 = Off, 1 = Sandbox, 2 = All)",
	},
	{
		key = "hands_allow_push",
		name = "sv_ic2_hands_allow_push",
		type = "bool",
		default = "1",
		notify = true,
		help = "Allow shoving players with Shift + LMB in passive IC2 Hands",
	},
	{
		key = "hands_allow_combat",
		name = "sv_ic2_hands_allow_combat",
		type = "bool",
		default = "1",
		notify = true,
		help = "Allow combat-mode fist damage with IC2 Hands",
	},
	{
		key = "hands_door_kick",
		name = "sv_ic2_hands_door_kick",
		type = "bool",
		default = "1",
		notify = true,
		help = "Allow punching unlocked rotating doors open in combat mode",
	},
	{
		key = "muzzle_aim",
		name = "sv_ic2_muzzle_aim",
		type = "int",
		min = I.BOUNDS.muzzle_aim_min,
		max = I.BOUNDS.muzzle_aim_max,
		default = "0",
		notify = true,
		help = "Muzzle-based bullet/crosshair aim (0 = Off, 1 = Client choice, 2 = Force on)",
	},
	{
		key = "muzzle_ads",
		name = "sv_ic2_muzzle_ads",
		type = "bool",
		default = "0",
		notify = true,
		help = "Keep muzzle bullet redirection while aiming down sights",
	},
}

I.SV_CVARS = {}
I.SV_CVAR_BY_NAME = {}

for i = 1, #SV_CVAR_DEFS do
	local def = SV_CVAR_DEFS[i]
	local flags = def.notify and SV_FLAGS_NOTIFY or SV_FLAGS_QUIET
	local cvar = CreateConVar(def.name, def.default, flags, def.help, def.min, def.max)
	local spec = {
		cvar = cvar,
		name = def.name,
		type = def.type,
		min = def.min,
		max = def.max,
		default = def.default,
	}

	I.SV_CVARS[def.key] = spec
	I.SV_CVAR_BY_NAME[def.name] = spec
end
