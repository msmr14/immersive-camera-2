local I = IC2._I
local SV_CVARS = I.SV_CVARS
local CFG = I.CFG

local LocalPlayer = LocalPlayer
local IsValid = IsValid
local math_Clamp = math.Clamp
local string_find = string.find
local string_lower = string.lower

local CROSSBOW_SCOPE_FOV = 25

local BLACKLIST = {
	["gmod_camera"] = true,
	["gmod_tool"] = true,
	["weapon_physgun"] = true,
}

local function isActiveThisFrame()
	local fn = I.IsActiveThisFrame
	return fn ~= nil and fn()
end

-- Returns (isAiming: boolean, aimProgress: number|nil in [0..1])
-- aimProgress is continuous when the weapon base exposes it (ARC9, ArcCW, TFA, MW Base),
-- allowing CalcView to stay locked 1:1 to the weapon's own ADS animation.
local function getWeaponAimState(ply, wep)
	if not IsValid(wep) then return false, 0 end
	if wep.IC2_DisableADSCheck then return false, 0 end
	if wep.IC2_IsAiming then
		local aiming = wep:IC2_IsAiming() == true
		return aiming, nil
	end

	-- ARC9 (continuous GetSightAmount 0..1)
	if wep.ARC9 then
		local amt = wep.GetSightAmount and math_Clamp(wep:GetSightAmount(), 0, 1) or 0
		local inSights = wep.GetInSights and wep:GetInSights() == true
		return inSights or amt > 0.001, amt
	end

	-- ArcCW (continuous GetSightDelta 1..0 -> progress 0..1)
	if wep.ArcCW then
		local amt = wep.GetSightDelta and math_Clamp(1 - wep:GetSightDelta(), 0, 1) or nil
		local sightsState = (ArcCW and ArcCW.STATE_SIGHTS) or 2
		local inSights = wep.GetState and wep:GetState() == sightsState
		return inSights or (amt ~= nil and amt > 0.001), amt
	end

	-- TFA (continuous IronSightsProgress 0..1)
	if wep.IsTFAWeapon then
		local amt = (wep.GetIronSightsProgress and wep:GetIronSightsProgress()) or wep.IronSightsProgress
		if amt ~= nil then
			amt = math_Clamp(amt, 0, 1)
		end
		local inSights = wep.GetIronSights and wep:GetIronSights() == true
		return inSights or (amt ~= nil and amt > 0.001), amt
	end

	-- CW 2.0
	if wep.CW20Weapon then
		local aimingState = CW_AIMING or 2
		if wep.dt and wep.dt.State == aimingState then
			return true, nil
		end
		return false, 0
	end

	-- MW Base (MG Base, continuous GetAimDelta 0..1)
	if wep.GetAimDelta then
		local amt = math_Clamp(wep:GetAimDelta(), 0, 1)
		local inSights = wep.GetIsAiming and wep:GetIsAiming() == true
		return inSights or amt > 0.001, amt
	end
	if wep.GetIsAiming and wep:GetIsAiming() then
		return true, nil
	end

	-- FAS 2.0
	if wep.IsFAS2Weapon and wep.dt and wep.dt.Status == (FAS_STAT_ADS or 1) then
		return true, nil
	end

	-- Generic SWEP ADS getters & networked flags
	if (wep.GetIronSights and wep:GetIronSights())
		or (wep.GetInSights and wep:GetInSights())
		or (wep.GetIronsights and wep:GetIronsights())
		or (wep.GetAiming and wep:GetAiming())
		or wep:GetNWBool("Ironsights", false)
		or wep:GetNWBool("IronSights", false)
		or wep:GetNWBool("M9K_Ironsights", false) then
		return true, nil
	end

	-- HL2 Crossbow scope zooms to 20 deg; threshold avoids false triggers from minor FOV effects
	if wep:GetClass() == "weapon_crossbow" and ply:GetFOV() <= CROSSBOW_SCOPE_FOV then
		return true, nil
	end

	-- Legacy M9K / CSS SWEP fallback (only for weapons that explicitly define IronSightsPos)
	if wep.IronSightsPos ~= nil and not wep.IC2_NoRightClickADS and ply:KeyDown(IN_ATTACK2) then
		return true, nil
	end

	return false, 0
end

-- Returns (canImmerse: boolean, isAiming: boolean, aimProgress: number|nil)
local function getImmerseState(ply)
	-- Read replicated server ConVars live (workaround for GMod ConVar callback issue #3740)
	if not SV_CVARS.enable.cvar:GetBool() then return false, false, nil end
	if not ply:Alive()
		or ply:InVehicle()
		or ply:GetViewEntity() ~= ply
		or ply:GetObserverMode() ~= OBS_MODE_NONE
		or ply:KeyDown(IN_ZOOM)
		or ply:GetNWBool("RagmodRagdoll", false)
		or ply:GetNWBool("IsRagdoll", false) then
		return false, false, nil
	end

	local handsOnly = SV_CVARS.hands_only.cvar:GetBool()
	local wep = ply:GetActiveWeapon()

	if IsValid(wep) then
		local class = wep:GetClass()
		if BLACKLIST[class] or wep.NoImmersiveCam or wep.IC2_Blacklist then
			return false, false, nil
		end

		-- Yield cleanly to ARC9 attachment customization menu
		if wep.ARC9 and wep.GetCustomize and wep:GetCustomize() then
			return false, false, nil
		end

		if handsOnly then
			local lclass = string_lower(class)
			if not wep.IsIC2Hands
				and not string_find(lclass, "hands", 1, true)
				and not string_find(lclass, "fist", 1, true) then
				return false, false, nil
			end
		end

		if SV_CVARS.ads.cvar:GetBool() then
			local isAiming, aimProgress = getWeaponAimState(ply, wep)
			if isAiming then
				return false, true, aimProgress
			end
			return true, false, aimProgress
		end
	elseif handsOnly then
		return false, false, nil
	end

	return true, false, nil
end

local function shouldImmerse(ply)
	local ok = getImmerseState(ply)
	return ok
end

local function shouldHideViewModel(ply, wep)
	local s = I.S
	if not s or not isActiveThisFrame() or not s.hideVM or not CFG.hide_viewmodel then
		return false
	end
	if VManip and VManip.IsActive and VManip:IsActive() then
		return false
	end
	if IsValid(wep)
		and (wep.IC2_ShowViewModel
			or BLACKLIST[wep:GetClass()]
			or wep.NoImmersiveCam
			or wep.IC2_Blacklist) then
		return false
	end

	return true
end

I.GetWeaponAimState = getWeaponAimState
I.GetImmerseState = getImmerseState
I.ShouldImmerse = shouldImmerse
I.ShouldHideViewModel = shouldHideViewModel

function IC2.GetWeight()
	local s = I.S
	return (s and isActiveThisFrame()) and s.camWeight or 0
end

function IC2.IsActive()
	local s = I.S
	return s ~= nil and isActiveThisFrame() and s.camWeight > 0.05
end

function IC2.IsViewModelHidden()
	local ply = LocalPlayer()
	if not IsValid(ply) then return false end

	return shouldHideViewModel(ply, ply:GetActiveWeapon())
end
