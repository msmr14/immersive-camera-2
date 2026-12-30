local I = IC2._I
local SV_CVARS = I.SV_CVARS
local isFiniteNumber = I.IsFiniteNumber
local isPlayerInExternalVehicle = I.IsPlayerInExternalVehicle

local IsValid = IsValid
local Vector = Vector
local Angle = Angle
local LocalToWorld = LocalToWorld
local isvector = isvector
local isangle = isangle
local isfunction = isfunction
local isnumber = isnumber
local isstring = isstring
local istable = istable
local pcall = pcall
local ErrorNoHalt = ErrorNoHalt
local string_lower = string.lower
local util_TraceLine = util.TraceLine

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

-- Holdtype muzzle fallback offsets adapted from Dobrograd weapon_bteam_base
local HOLDTYPE_MUZZLE_OFFSETS = {
	_default = {Vector(10, 0.65, 3.5), Angle(-2, 5, 0)},
	revolver = {Vector(8, 0.65, 4), Angle(-2, 5, 0)},
	pistol = {Vector(10, 0.25, 3.5), Angle(-2, 5, 0)},
	ar2 = {Vector(25, -1, 7.5), Angle(-9, 0, 0)},
	smg = {Vector(12, -1, 7.5), Angle(-9, 0, 0)},
	shotgun = {Vector(24, -1, 7.0), Angle(-8, 0, 0)},
	crossbow = {Vector(22, -0.5, 6.5), Angle(-6, 0, 0)},
	duel = {Vector(9, 1, 3.5), Angle(0, 11, 0)},
	rpg = {Vector(22, 0, 7.0), Angle(-5, 0, 0)},
}

local STD_MUZZLE_ATTS = {"muzzle", "muzzle_flash", "muzzle_1", "muzzle1", "1"}
local MW_MUZZLE_ATTS = {"muzzle", "tag_flash", "muzzle_flash", "1"}

local MAX_MUZZLE_DIST_SQR = 64 * 64
local ALREADY_OFFSET_DIST_SQR = 20 * 20
local MIN_DIR_ALIGN_DOT = 0.45
local CROSSBOW_SCOPE_FOV = 25
local AIM_EPSILON = 0.001

local loggedMuzzleErrors = {}
local inMuzzleRedirect = false

local wallFilter = {nil, nil, nil, nil}
local wallTraceOut = {}
local wallTrace = {
	start = Vector(0, 0, 0),
	endpos = Vector(0, 0, 0),
	filter = wallFilter,
	mask = MASK_SHOT_HULL,
	output = wallTraceOut,
}

I.DEFAULT_BLACKLIST = DEFAULT_BLACKLIST
I.NON_ADS_HOLDTYPES = NON_ADS_HOLDTYPES

local function isFiniteVector(v)
	return isvector(v) and isFiniteNumber(v.x) and isFiniteNumber(v.y) and isFiniteNumber(v.z)
end

local function isFiniteAngle(a)
	return isangle(a) and isFiniteNumber(a.p) and isFiniteNumber(a.y) and isFiniteNumber(a.r)
end

local function isMWBaseWeapon(wep)
	if wep.IsMGWeapon == true or wep.IsMWBase == true or wep.Base == "mg_base" then
		return true
	end
	if isstring(wep.Base) and weapons and isfunction(weapons.IsBasedOn) then
		return weapons.IsBasedOn(wep:GetClass(), "mg_base") == true
	end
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

local function clampProgress(val)
	if not isnumber(val) or val ~= val then return nil end
	if val < 0 then return 0 end
	if val > 1 then return 1 end
	return val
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

-- Shared authoritative ADS check (used on both server and client so clients cannot spoof ADS)
local function getSharedWeaponAimState(ply, wep)
	if not IsValid(wep) or wep.IC2_DisableADSCheck then return false, 0 end

	if wep.ARC9 then
		local amt = isfunction(wep.GetSightAmount) and clampProgress(wep:GetSightAmount()) or nil
		local blocked = (isfunction(wep.GetSafe) and wep:GetSafe() == true)
			or (isfunction(wep.GetIsNearWall) and wep:GetIsNearWall() == true)
		local inSights = not blocked and isfunction(wep.GetInSights) and wep:GetInSights() == true
		if inSights and amt == nil then return true, nil end
		return inSights or (amt ~= nil and amt > AIM_EPSILON), amt
	end

	if wep.ArcticTacRP then
		local amt = isfunction(wep.GetSightAmount) and clampProgress(wep:GetSightAmount()) or nil
		local rawLevel = isfunction(wep.GetScopeLevel) and wep:GetScopeLevel() or nil
		local inSights = isnumber(rawLevel) and rawLevel > 0
		if inSights and amt == nil then return true, nil end
		return inSights or (amt ~= nil and amt > AIM_EPSILON), amt
	end

	if wep.ArcCW then
		local rawDelta = isfunction(wep.GetSightDelta) and clampProgress(wep:GetSightDelta()) or nil
		local amt = rawDelta ~= nil and (1 - rawDelta) or nil
		local sightsState = (ArcCW and ArcCW.STATE_SIGHTS) or 2
		local inSights = isfunction(wep.GetState) and wep:GetState() == sightsState
		if inSights and amt == nil then return true, nil end
		return inSights or (amt ~= nil and amt > AIM_EPSILON), amt
	end

	if wep.IsTFAWeapon then
		local rawProg = isfunction(wep.GetIronSightsProgress)
			and wep:GetIronSightsProgress()
			or wep.IronSightsProgress
		local amt = clampProgress(rawProg)
		local inSights = isfunction(wep.GetIronSights) and wep:GetIronSights() == true
		if inSights and amt == nil then return true, nil end
		return inSights or (amt ~= nil and amt > AIM_EPSILON), amt
	end

	if wep.CW20Weapon then
		local aimingState = CW_AIMING or 2
		return (wep.dt and wep.dt.State == aimingState) == true, nil
	end

	if isMWBaseWeapon(wep) then
		local amt = isfunction(wep.GetAimDelta) and clampProgress(wep:GetAimDelta()) or nil
		local inSights = isfunction(wep.GetIsAiming) and wep:GetIsAiming() == true
		if inSights and amt == nil then return true, nil end
		return inSights or (amt ~= nil and amt > AIM_EPSILON), amt
	end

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

	if isvector(wep.IronSightsPos) and not wep.IronSightsPos:IsZero() and not wep.IC2_NoRightClickADS then
		local ht = isfunction(wep.GetHoldType) and wep:GetHoldType() or wep.HoldType
		local lht = isstring(ht) and string_lower(ht) or ""
		if not NON_ADS_HOLDTYPES[lht] and ply:KeyDown(IN_ATTACK2) then
			return true, nil
		end
	end

	return false, 0
end

I.IsMWBaseWeapon = isMWBaseWeapon
I.IsPlayerRagdolled = isPlayerRagdolled
I.GetSharedWeaponAimState = getSharedWeaponAimState

function I.IsMuzzleAimActiveFor(ply)
	if not IsValid(ply) or not SV_CVARS.enable.cvar:GetBool() then return false end
	local mode = SV_CVARS.muzzle_aim.cvar:GetInt()
	if mode == 2 then return true end
	if mode ~= 1 then return false end
	if SERVER then
		return I.IsMuzzleAimSubscribed ~= nil and I.IsMuzzleAimSubscribed(ply)
	end
	return I.CFG ~= nil and I.CFG.muzzle_aim == true
end

local function tryAttachment(ent, attRef)
	if not IsValid(ent) or attRef == nil then return nil end
	local id = isnumber(attRef) and attRef or ent:LookupAttachment(attRef)
	if not id or id <= 0 then return nil end
	local att = ent:GetAttachment(id)
	if not att or not isFiniteVector(att.Pos) or att.Pos:IsZero() or not isFiniteAngle(att.Ang) then
		return nil
	end
	return att.Pos, att.Ang:Forward()
end

local function tryAttachmentList(ent, list)
	if not IsValid(ent) then return nil end
	for i = 1, #list do
		local pos, dir = tryAttachment(ent, list[i])
		if pos then return pos, dir end
	end
	return nil
end

local function isWeaponEligibleForMuzzle(ply, wep)
	if not IsValid(ply) or not ply:Alive() or not IsValid(wep) then return false end
	if wep.IsIC2Hands or wep.IsBTeamWeapon or wep.IC2_DisableMuzzleAim then return false end
	if DEFAULT_BLACKLIST[wep:GetClass()] then return false end
	if isPlayerInExternalVehicle(ply) or ply:GetObserverMode() ~= OBS_MODE_NONE then return false end
	if ply:GetNoDraw() or isPlayerRagdolled(ply) then return false end

	local ht = isfunction(wep.GetHoldType) and wep:GetHoldType() or wep.HoldType
	local lht = isstring(ht) and string_lower(ht) or ""
	if NON_ADS_HOLDTYPES[lht] then return false end

	return true
end

local function resolveWeaponMuzzleEntity(wep, preferClientVisual)
	if not CLIENT or not preferClientVisual then
		return wep
	end
	if wep.ARC9 and isfunction(wep.GetWM) then
		local wm = wep:GetWM()
		if IsValid(wm) then return wm end
	end
	if wep.ArcCW and IsValid(wep.WMModel) then
		return wep.WMModel
	end
	if wep.CW20Weapon and IsValid(wep.WMEnt) then
		return wep.WMEnt
	end
	if isMWBaseWeapon(wep) and IsValid(wep.m_WorldModel) then
		return wep.m_WorldModel
	end
	return wep
end

function I.ResolveMuzzleShot(ply, wep, preferClientVisual)
	if not isWeaponEligibleForMuzzle(ply, wep) then return nil end

	local eyePos = ply:GetShootPos()
	local aimVec = ply:GetAimVector()
	local pos, dir

	if isfunction(wep.IC2_GetMuzzle) then
		local ok, cPos, cDir = pcall(wep.IC2_GetMuzzle, wep, ply)
		if ok and isFiniteVector(cPos) then
			pos = cPos
			dir = isFiniteVector(cDir) and cDir:GetNormalized() or aimVec
		elseif not ok then
			local cls = wep:GetClass()
			if not loggedMuzzleErrors[cls] then
				loggedMuzzleErrors[cls] = true
				ErrorNoHalt("IC2: IC2_GetMuzzle error in ", cls, ": ", cPos, "\n")
			end
		end
	end

	local srcEnt = resolveWeaponMuzzleEntity(wep, preferClientVisual)
	if not pos then
		if wep.IsTFAWeapon then
			local tfaAtt = isfunction(wep.GetMuzzleAttachment) and wep:GetMuzzleAttachment() or wep.MuzzleAttachment
			pos, dir = tryAttachment(srcEnt, tfaAtt)
		elseif isMWBaseWeapon(wep) then
			pos, dir = tryAttachmentList(srcEnt, MW_MUZZLE_ATTS)
		elseif wep.ArcCW then
			pos, dir = tryAttachment(srcEnt, wep.MuzzleEffectAttachment)
		end
	end

	if not pos then
		if wep.MuzzleAttachment ~= nil then
			pos, dir = tryAttachment(srcEnt, wep.MuzzleAttachment)
		end
		if not pos then
			pos, dir = tryAttachmentList(srcEnt, STD_MUZZLE_ATTS)
		end
	end

	-- Fallback: right-hand bone attachment with holdtype offset (fixes Dobrograd attID == 0 truthy bug)
	if not pos or pos:DistToSqr(eyePos) > MAX_MUZZLE_DIST_SQR then
		local attID = ply:LookupAttachment("anim_attachment_rh")
		if attID and attID > 0 then
			local att = ply:GetAttachment(attID)
			if att and isFiniteVector(att.Pos) and not att.Pos:IsZero() and isFiniteAngle(att.Ang) then
				local ht = isfunction(wep.GetHoldType) and wep:GetHoldType() or wep.HoldType
				local lht = isstring(ht) and string_lower(ht) or ""
				local off = HOLDTYPE_MUZZLE_OFFSETS[lht] or HOLDTYPE_MUZZLE_OFFSETS._default
				local wPos, wAng = LocalToWorld(off[1], off[2], att.Pos, att.Ang)
				if isFiniteVector(wPos) and isFiniteAngle(wAng)
					and wPos:DistToSqr(eyePos) <= MAX_MUZZLE_DIST_SQR then
					pos = wPos
					dir = wAng:Forward()
				end
			end
		end
	end

	if not pos or pos:DistToSqr(eyePos) > MAX_MUZZLE_DIST_SQR then
		return nil
	end

	-- Guard against broken/backwards Workshop muzzle attachments
	if not isFiniteVector(dir) or dir:LengthSqr() < 0.01 then
		dir = aimVec
	else
		dir = dir:GetNormalized()
		if dir:Dot(aimVec) < MIN_DIR_ALIGN_DOT then
			dir = aimVec
		end
	end

	return pos, dir, srcEnt
end

function I.ClampMuzzleToWall(ply, wep, wmEnt, muzzlePos)
	local eyePos = ply:GetShootPos()
	local count = 1
	wallFilter[1] = ply
	if IsValid(wep) then
		count = count + 1
		wallFilter[count] = wep
	end
	if IsValid(wmEnt) and wmEnt ~= wep then
		count = count + 1
		wallFilter[count] = wmEnt
	end
	local veh = ply:GetVehicle()
	if IsValid(veh) then
		count = count + 1
		wallFilter[count] = veh
	end
	for i = count + 1, 4 do
		wallFilter[i] = nil
	end

	wallTrace.start:Set(eyePos)
	wallTrace.endpos:Set(muzzlePos)
	util_TraceLine(wallTrace)

	for i = 1, 4 do
		wallFilter[i] = nil
	end

	if wallTraceOut.StartSolid then
		return eyePos, true
	end

	if wallTraceOut.Hit and isFiniteVector(wallTraceOut.HitPos) then
		local delta = muzzlePos - eyePos
		local len = delta:Length()
		if len > 0.01 then
			local dist = (wallTraceOut.Fraction or 0) * len - 1.5
			if dist < 0 then dist = 0 end
			return eyePos + (delta / len) * dist, true
		end
		return eyePos, true
	end

	return muzzlePos, false
end

local function computeRedirectedBullet(ent, wep)
	local muzzlePos, muzzleDir, wmEnt = I.ResolveMuzzleShot(ent, wep, false)
	if not muzzlePos then return nil end
	local safeSrc = I.ClampMuzzleToWall(ent, wep, wmEnt, muzzlePos)
	return safeSrc, muzzleDir
end

hook.Add("EntityFireBullets", "IC2_MuzzleAimBullets", function(ent, data)
	if inMuzzleRedirect then return end
	if not IsValid(ent) or not ent:IsPlayer() or not ent:Alive() then return end
	if not istable(data) then return end
	if not I.IsMuzzleAimActiveFor(ent) then return end

	local wep = ent:GetActiveWeapon()
	if not IsValid(wep) then return end

	local isAiming = getSharedWeaponAimState(ent, wep)
	local keepInADS = SV_CVARS.muzzle_ads.cvar:GetBool()
	local mode = SV_CVARS.muzzle_aim.cvar:GetInt()
	if CLIENT and mode ~= 2 then
		local s = I.S
		if s and s.inADSSettled and not keepInADS then return end
		if I.IsActiveThisFrame and not I.IsActiveThisFrame() then return end
	end
	if isAiming and not keepInADS then return end

	-- Skip weapons that already originate shots away from eye (e.g. turrets, vehicles, bteam)
	local eyePos = ent:GetShootPos()
	if not isFiniteVector(data.Src) or data.Src:DistToSqr(eyePos) > ALREADY_OFFSET_DIST_SQR then
		return
	end

	inMuzzleRedirect = true
	local ok, safeSrc, muzzleDir = pcall(computeRedirectedBullet, ent, wep)
	inMuzzleRedirect = false

	if not ok then
		local cls = wep:GetClass()
		if not loggedMuzzleErrors[cls] then
			loggedMuzzleErrors[cls] = true
			ErrorNoHalt("IC2: muzzle redirect error in ", cls, ": ", safeSrc, "\n")
		end
		return
	end
	if not safeSrc then return end

	data.Src = safeSrc
	data.Dir = muzzleDir
end)
