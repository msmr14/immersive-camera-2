local I = IC2._I
local SV_CVARS = I.SV_CVARS
local CFG = I.CFG

local LocalPlayer = LocalPlayer
local IsValid = IsValid
local CurTime = CurTime
local math_Clamp = math.Clamp
local string_find = string.find
local string_lower = string.lower
local isfunction = isfunction
local isnumber = isnumber
local isstring = isstring
local isvector = isvector
local pcall = pcall
local ErrorNoHalt = ErrorNoHalt

local loggedAdapterErrors = {}

local CROSSBOW_SCOPE_FOV = 25
local AIM_EPSILON = 0.001
local VMANIP_GRACE_SEC = 0.12

local DEFAULT_BLACKLIST = {
	["gmod_camera"] = true,
	["gmod_tool"] = true,
	["weapon_physgun"] = true,
}

local NON_ADS_HOLDTYPES = {
	["melee"] = true,
	["melee2"] = true,
	["knife"] = true,
	["fist"] = true,
	["grenade"] = true,
	["slam"] = true,
	["camera"] = true,
	["physgun"] = true,
}

local handsClassCache = {}
local customAdapters = {}
local vmanipGraceUntil = 0

local function clampProgress(val)
	if not isnumber(val) or val ~= val then return nil end

	return math_Clamp(val, 0, 1)
end

local function isActiveThisFrame()
	local fn = I.IsActiveThisFrame
	return fn ~= nil and fn()
end

local function isWeaponHardBlacklisted(wep)
	if not IsValid(wep) then return false end

	local class = wep:GetClass()
	if DEFAULT_BLACKLIST[class] then return true end

	return wep.NoImmersiveCam == true or wep.IC2_Blacklist == true
end

local function isWeaponBlacklisted(wep)
	if not IsValid(wep) then return false end
	if isWeaponHardBlacklisted(wep) then return true end

	return I.IsWeaponUserBlacklisted(wep:GetClass())
end

local function isHandsClass(wep)
	if wep.IsIC2Hands then return true end

	local class = wep:GetClass()
	local cached = handsClassCache[class]
	if cached ~= nil then
		return cached
	end

	local lclass = string_lower(class)
	local matched = string_find(lclass, "hands", 1, true) ~= nil
		or string_find(lclass, "fist", 1, true) ~= nil
		or string_find(lclass, "unarmed", 1, true) ~= nil
		or lclass == "keys"
	handsClassCache[class] = matched

	return matched
end

local function isVManipActive()
	local now = CurTime()
	if VManip and isfunction(VManip.IsActive) and VManip:IsActive() then
		vmanipGraceUntil = now + VMANIP_GRACE_SEC
		return true
	end

	if VManip and isstring(VManip.CurAnim) and VManip.CurAnim ~= "" then
		vmanipGraceUntil = now + VMANIP_GRACE_SEC
		return true
	end

	if now < vmanipGraceUntil then
		return true
	end

	return false
end

local function isMWBaseWeapon(wep)
	return wep.IsMGWeapon == true
		or wep.IsMWBase == true
		or wep.Base == "mg_base"
end

local function isWeaponCustomizing(wep)
	if wep.ARC9 and isfunction(wep.GetCustomize) and wep:GetCustomize() then
		return true
	end

	if wep.ArcticTacRP and isfunction(wep.GetCustomize) and wep:GetCustomize() then
		return true
	end

	if wep.ArcCW and isfunction(wep.GetState) then
		local custState = (ArcCW and ArcCW.STATE_CUSTOMIZE) or 4
		if wep:GetState() == custState then
			return true
		end
	end

	if wep.IsTFAWeapon and isfunction(wep.GetCustomizing) and wep:GetCustomizing() then
		return true
	end

	if isMWBaseWeapon(wep) and isfunction(wep.IsCustomizing) and wep:IsCustomizing() then
		return true
	end

	if wep.CW20Weapon and wep.dt and wep.dt.State == (CW_CUSTOMIZE or 4) then
		return true
	end

	if wep.IsFAS2Weapon and wep.dt and wep.dt.Status == (FAS_STAT_CUSTOMIZE or 3) then
		return true
	end

	return false
end

local function isPlayerInExternalVehicle(ply)
	if ply:InVehicle() then return true end
	if IsValid(ply:GetDrivingEntity()) then return true end
	if IsValid(ply:GetNWEntity("GlideVehicle")) then return true end
	if isfunction(ply.lvsGetVehicle) and IsValid(ply:lvsGetVehicle()) then return true end
	if isfunction(ply.lfsGetPlane) and IsValid(ply:lfsGetPlane()) then return true end
	if isfunction(ply.GetSimfphys) and IsValid(ply:GetSimfphys()) then return true end

	return false
end

local function isPlayerRagdolled(ply)
	if ply.Fake == true then return true end
	if ply:GetNWBool("RagmodRagdoll", false) or ply:GetNW2Bool("RagmodRagdoll", false) then return true end
	if ply:GetNWBool("IsRagdoll", false) or ply:GetNW2Bool("IsRagdoll", false) then return true end
	if ply:GetNWBool("IsRagdolled", false) or ply:GetNW2Bool("IsRagdolled", false) then return true end
	if ply:GetNWBool("Ragmod", false) or ply:GetNW2Bool("Ragmod", false) then return true end
	if IsValid(ply:GetNWEntity("RagmodRagdoll")) or IsValid(ply:GetNW2Entity("RagmodRagdoll")) then return true end
	if IsValid(ply:GetNWEntity("rm_Ragdoll")) or IsValid(ply:GetNW2Entity("rm_Ragdoll")) then return true end
	if IsValid(ply:GetNWEntity("Ragdoll")) or IsValid(ply:GetNW2Entity("Ragdoll")) then return true end

	return false
end

local function isAimBoolTrue(val)
	return val == true or (isnumber(val) and val > 0)
end

local function isGenericAiming(wep)
	if isfunction(wep.GetIronSights) and isAimBoolTrue(wep:GetIronSights()) then return true end
	if isfunction(wep.GetInSights) and isAimBoolTrue(wep:GetInSights()) then return true end
	if isfunction(wep.GetIronsights) and isAimBoolTrue(wep:GetIronsights()) then return true end
	if isfunction(wep.GetAiming) and isAimBoolTrue(wep:GetAiming()) then return true end
	if wep:GetNWBool("Ironsights", false) or wep:GetNWBool("IronSights", false) then return true end
	if wep:GetNWBool("M9K_Ironsights", false) then return true end
	if wep:GetNW2Bool("Ironsights", false) or wep:GetNW2Bool("IronSights", false) then return true end

	return false
end

-- Returns (isAiming: boolean, aimProgress: number|nil in [0..1])
local function getWeaponAimState(ply, wep)
	if not IsValid(wep) or wep.IC2_DisableADSCheck then return false, 0 end

	if isfunction(wep.IC2_IsAiming) then
		local ok, aiming, progress = pcall(wep.IC2_IsAiming, wep)
		if ok then
			return aiming == true, clampProgress(progress)
		end
		local class = wep:GetClass()
		if not loggedAdapterErrors[class] then
			loggedAdapterErrors[class] = true
			ErrorNoHalt("IC2: IC2_IsAiming error in ", class, ": ", aiming, "\n")
		end
		return false, 0
	end

	for i = 1, #customAdapters do
		local adapter = customAdapters[i]
		local ok, handled, aiming, progress = pcall(adapter.fn, ply, wep)
		if ok and handled then
			return aiming == true, clampProgress(progress)
		elseif not ok and not loggedAdapterErrors[adapter.name] then
			loggedAdapterErrors[adapter.name] = true
			ErrorNoHalt("IC2: weapon adapter error in ", adapter.name, ": ", handled, "\n")
		end
	end

	-- ARC9 (ThinkSights clears local sighted on Safe/NearWall without clearing InSights)
	if wep.ARC9 then
		local amt = isfunction(wep.GetSightAmount) and clampProgress(wep:GetSightAmount()) or nil
		local blocked = (isfunction(wep.GetSafe) and wep:GetSafe() == true)
			or (isfunction(wep.GetIsNearWall) and wep:GetIsNearWall() == true)
		local inSights = not blocked and isfunction(wep.GetInSights) and wep:GetInSights() == true
		if inSights and amt == nil then return true, nil end
		return inSights or (amt ~= nil and amt > AIM_EPSILON), amt or 0
	end

	-- TacRP (ArcticTacRP: GetSightAmount 0..1, GetScopeLevel > 0)
	if wep.ArcticTacRP then
		local amt = isfunction(wep.GetSightAmount) and clampProgress(wep:GetSightAmount()) or nil
		local rawLevel = isfunction(wep.GetScopeLevel) and wep:GetScopeLevel() or nil
		local inSights = isnumber(rawLevel) and rawLevel > 0
		if inSights and amt == nil then return true, nil end
		return inSights or (amt ~= nil and amt > AIM_EPSILON), amt or 0
	end

	-- ArcCW (continuous GetSightDelta 1..0 -> progress 0..1)
	if wep.ArcCW then
		local rawDelta = isfunction(wep.GetSightDelta) and clampProgress(wep:GetSightDelta()) or nil
		local amt = rawDelta ~= nil and (1 - rawDelta) or nil
		local sightsState = (ArcCW and ArcCW.STATE_SIGHTS) or 2
		local inSights = isfunction(wep.GetState) and wep:GetState() == sightsState
		if inSights and amt == nil then return true, nil end
		return inSights or (amt ~= nil and amt > AIM_EPSILON), amt
	end

	-- TFA (continuous IronSightsProgress 0..1)
	if wep.IsTFAWeapon then
		local rawProg = isfunction(wep.GetIronSightsProgress)
			and wep:GetIronSightsProgress()
			or wep.IronSightsProgress
		local amt = clampProgress(rawProg)
		local inSights = isfunction(wep.GetIronSights) and wep:GetIronSights() == true
		if inSights and amt == nil then return true, nil end
		return inSights or (amt ~= nil and amt > AIM_EPSILON), amt
	end

	-- CW 2.0
	if wep.CW20Weapon then
		local aimingState = CW_AIMING or 2
		if wep.dt and wep.dt.State == aimingState then
			return true, nil
		end

		return false, 0
	end

	-- MW Base / MG Base
	if isMWBaseWeapon(wep) then
		local amt = isfunction(wep.GetAimDelta) and clampProgress(wep:GetAimDelta()) or nil
		local inSights = isfunction(wep.GetIsAiming) and wep:GetIsAiming() == true
		if inSights and amt == nil then return true, nil end
		return inSights or (amt ~= nil and amt > AIM_EPSILON), amt
	end

	-- FAS 2.0 (return explicitly so hipfire/bipod RMB does not fall through)
	if wep.IsFAS2Weapon then
		local ads = wep.dt and wep.dt.Status == (FAS_STAT_ADS or 1)
		return ads == true, ads and nil or 0
	end

	if isGenericAiming(wep) then
		return true, nil
	end

	if wep:GetClass() == "weapon_crossbow" and ply:GetFOV() <= CROSSBOW_SCOPE_FOV then
		return true, nil
	end

	-- Legacy M9K/CSS fallback: require non-zero vector and non-melee holdtype
	if isvector(wep.IronSightsPos) and not wep.IronSightsPos:IsZero() and not wep.IC2_NoRightClickADS then
		local ht = isfunction(wep.GetHoldType) and wep:GetHoldType() or wep.HoldType
		local lht = isstring(ht) and string_lower(ht) or ""
		if not NON_ADS_HOLDTYPES[lht] and ply:KeyDown(IN_ATTACK2) then
			return true, nil
		end
	end

	return false, 0
end

-- Returns (canImmerse, isAiming, aimProgress, instantExit)
local function getImmerseState(ply)
	if not CFG.enable or not SV_CVARS.enable.cvar:GetBool() then
		return false, false, nil, false
	end

	if not ply:Alive()
		or isPlayerInExternalVehicle(ply)
		or ply:GetViewEntity() ~= ply
		or ply:GetObserverMode() ~= OBS_MODE_NONE
		or ply:IsPlayingTaunt()
		or ply:GetNoDraw()
		or (g_VR ~= nil and g_VR.active == true)
		or (ARC9 ~= nil and (ARC9.RTScopeRender or ARC9.PresetCam or ARC9.OverDraw)) then
		return false, false, nil, true
	end

	if isPlayerRagdolled(ply) then
		return false, false, nil, true
	end

	if ply:KeyDown(IN_ZOOM) then
		return false, false, nil, false
	end

	if hook.Run("IC2_ShouldDisable", ply) == true then
		return false, false, nil, true
	end

	local handsOnly = SV_CVARS.hands_only.cvar:GetBool()
	local wep = ply:GetActiveWeapon()

	if not IsValid(wep) then
		return not handsOnly, false, nil, false
	end

	if isWeaponBlacklisted(wep) then
		return false, false, nil, true
	end

	if isWeaponCustomizing(wep) then
		return false, false, nil, true
	end

	if handsOnly and not isHandsClass(wep) then
		return false, false, nil, false
	end

	local isAiming, aimProgress = getWeaponAimState(ply, wep)
	local adsMode = CFG.ads_mode or 0
	local disableOnADS = false
	if adsMode == 0 then
		disableOnADS = SV_CVARS.ads.cvar:GetBool()
	end

	if disableOnADS and isAiming then
		return false, true, aimProgress, false
	end

	return true, isAiming, aimProgress, false
end

local function shouldHideViewModel(_, wep)
	local s = I.S
	if not s or not isActiveThisFrame() or not s.drawBody or not s.hideVM or not CFG.hide_viewmodel then
		return false
	end

	if g_VR ~= nil and g_VR.active == true then
		return false
	end

	if render.GetRenderTarget() ~= nil then
		return false
	end

	if ARC9 ~= nil and (ARC9.RTScopeRender or ARC9.PresetCam or ARC9.OverDraw) then
		return false
	end

	if isVManipActive() then
		return false
	end

	if IsValid(wep) and (wep.IC2_ShowViewModel or isWeaponBlacklisted(wep)) then
		return false
	end

	return true
end

I.IsVManipActive = isVManipActive
I.IsWeaponHardBlacklisted = isWeaponHardBlacklisted
I.GetImmerseState = getImmerseState
I.ShouldHideViewModel = shouldHideViewModel

function IC2.RegisterWeaponAdapter(name, fn)
	if not isstring(name) or name == "" or not isfunction(fn) then return false end

	for i = 1, #customAdapters do
		if customAdapters[i].name == name then
			customAdapters[i].fn = fn
			return true
		end
	end

	customAdapters[#customAdapters + 1] = {name = name, fn = fn}

	return true
end

function IC2.UnregisterWeaponAdapter(name)
	if not name then return false end

	for i = 1, #customAdapters do
		if customAdapters[i].name == name then
			table.remove(customAdapters, i)
			return true
		end
	end

	return false
end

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
