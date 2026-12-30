local I = IC2._I
local SV_CVARS = I.SV_CVARS
local CFG = I.CFG

local LocalPlayer = LocalPlayer
local IsValid = IsValid
local CurTime = CurTime
local math_Clamp = math.Clamp
local string_find = string.find
local string_lower = string.lower
local table_remove = table.remove
local isfunction = isfunction
local isnumber = isnumber
local isstring = isstring
local pcall = pcall
local ErrorNoHalt = ErrorNoHalt

local DEFAULT_BLACKLIST = I.DEFAULT_BLACKLIST
local isMWBaseWeapon = I.IsMWBaseWeapon
local isPlayerInExternalVehicle = I.IsPlayerInExternalVehicle
local isPlayerRagdolled = I.IsPlayerRagdolled
local getSharedWeaponAimState = I.GetSharedWeaponAimState

local loggedAdapterErrors = {}

local VMANIP_GRACE_SEC = 0.12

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

-- Returns (isAiming: boolean, aimProgress: number|nil in [0..1])
local function getWeaponAimState(ply, wep)
	if not IsValid(wep) or wep.IC2_DisableADSCheck then return false, 0 end

	if isfunction(wep.IC2_IsAiming) then
		local ok, aiming, progress = pcall(wep.IC2_IsAiming, wep)
		if ok then
			return aiming == true, clampProgress(progress)
		end
		local errKey = "wep:" .. wep:GetClass()
		if not loggedAdapterErrors[errKey] then
			loggedAdapterErrors[errKey] = true
			ErrorNoHalt("IC2: IC2_IsAiming error in ", wep:GetClass(), ": ", aiming, "\n")
		end
		return false, 0
	end

	for i = 1, #customAdapters do
		local adapter = customAdapters[i]
		local ok, handled, aiming, progress = pcall(adapter.fn, ply, wep)
		if ok and handled then
			return aiming == true, clampProgress(progress)
		elseif not ok then
			local errKey = "adp:" .. adapter.name
			if not loggedAdapterErrors[errKey] then
				loggedAdapterErrors[errKey] = true
				ErrorNoHalt("IC2: weapon adapter error in ", adapter.name, ": ", handled, "\n")
			end
		end
	end

	return getSharedWeaponAimState(ply, wep)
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
		or (g_VR ~= nil and g_VR.active == true) then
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
			table_remove(customAdapters, i)
			return true
		end
	end

	return false
end

function IC2.GetWeight()
	local s = I.S
	return (s and isActiveThisFrame() and not s.inADSSettled) and s.camWeight or 0
end

function IC2.IsActive()
	local s = I.S
	return s ~= nil and isActiveThisFrame() and not s.inADSSettled and s.camWeight > 0.05
end

function IC2.IsViewModelHidden()
	local ply = LocalPlayer()
	if not IsValid(ply) then return false end

	return shouldHideViewModel(ply, ply:GetActiveWeapon())
end
