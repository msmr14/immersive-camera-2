IC2 = IC2 or {}
IC2.Version = "3.1.0"
IC2._I = IC2._I or {}

local I = IC2._I

I.BOUNDS = {
	offset_min = -8,
	offset_max = 8,
	fov_scale_min = 0.85,
	fov_scale_max = 1.15,
	znear_min = 0.5,
	znear_max = 3.5,
	smooth_min = 1,
	smooth_max = 50,
	transition_min = 0.2,
	transition_max = 20,
	dot_size_min = 1,
	dot_size_max = 10,
}

I.NET = {
	FLINCH = "IC2_DamageFlinch",
	SET_SV_CVAR = "IC2_SetServerConVar",
	SET_FLINCH_SUB = "IC2_SetFlinchSub",
}

I.SV_CVAR_TYPES = {
	bool = 0,
	int = 1,
	float = 2,
}

local SV_CVAR_FLAGS = SERVER and {FCVAR_REPLICATED, FCVAR_ARCHIVE, FCVAR_NOTIFY} or {FCVAR_REPLICATED}

local SV_CVAR_DEFS = {
	{
		key = "enable",
		name = "sv_immersive_cam_2",
		type = "bool",
		default = "1",
		help = "Enable or disable Immersive Camera 2 globally",
	},
	{
		key = "ads",
		name = "sv_immersive_cam_ads",
		type = "bool",
		default = "1",
		help = "Disable immersive camera when aiming down sights",
	},
	{
		key = "hands_only",
		name = "sv_immersive_cam_hands_only",
		type = "bool",
		default = "0",
		help = "Only enable immersive camera when holding hands or fists",
	},
	{
		key = "hands_max_mass",
		name = "sv_ic2_hands_max_mass",
		type = "float",
		min = 10,
		max = 500,
		default = "150",
		help = "Maximum prop mass (kg) players can carry with IC2 Hands",
	},
	{
		key = "hands_loadout",
		name = "sv_ic2_hands_loadout",
		type = "int",
		min = 0,
		max = 2,
		default = "1",
		help = "Auto-give IC2 Hands on spawn (0 = Off, 1 = Sandbox only, 2 = All gamemodes)",
	},
	{
		key = "hands_allow_push",
		name = "sv_ic2_hands_allow_push",
		type = "bool",
		default = "1",
		help = "Allow shoving players with Shift + Primary Attack using IC2 Hands",
	},
	{
		key = "hands_door_kick",
		name = "sv_ic2_hands_door_kick",
		type = "bool",
		default = "1",
		help = "Allow kicking closed doors open with IC2 Hands",
	},
}

I.SV_CVARS = {}
I.SV_CVAR_BY_NAME = {}

for i = 1, #SV_CVAR_DEFS do
	local def = SV_CVAR_DEFS[i]
	local cvar = CreateConVar(def.name, def.default, SV_CVAR_FLAGS, def.help, def.min, def.max)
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
