AddCSLuaFile()

if SERVER then
	AddCSLuaFile("ic2/sh_config.lua")
	AddCSLuaFile("ic2/sh_muzzle.lua")
	AddCSLuaFile("ic2/cl_config.lua")
	AddCSLuaFile("ic2/cl_ads.lua")
	AddCSLuaFile("ic2/cl_camera.lua")
	AddCSLuaFile("ic2/cl_hud.lua")
	AddCSLuaFile("ic2/cl_menu.lua")
end

include("ic2/sh_config.lua")
include("ic2/sh_muzzle.lua")

if SERVER then
	include("ic2/sv_network.lua")
end

if CLIENT then
	include("ic2/cl_config.lua")
	include("ic2/cl_ads.lua")
	include("ic2/cl_camera.lua")
	include("ic2/cl_hud.lua")
	include("ic2/cl_menu.lua")
end
