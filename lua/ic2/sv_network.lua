local I = IC2._I
local NET = I.NET
local SV_CVARS = I.SV_CVARS
local SV_CVAR_BY_NAME = I.SV_CVAR_BY_NAME
local SV_CVAR_TYPES = I.SV_CVAR_TYPES
local isFiniteNumber = I.IsFiniteNumber
local checkAdminAccess = I.CheckAdminAccess

util.AddNetworkString(NET.FLINCH)
util.AddNetworkString(NET.SET_SV_CVAR)
util.AddNetworkString(NET.SET_FLINCH_SUB)
util.AddNetworkString(NET.SET_MUZZLE_AIM_SUB)
util.AddNetworkString(NET.FLINCH_RESYNC)

local IsValid = IsValid
local CurTime = CurTime
local Angle = Angle
local bit_band = bit.band
local math_Clamp = math.Clamp
local math_Round = math.Round
local math_max = math.max
local math_min = math.min

local MAX_CVAR_NAME_LEN = 64
local CFG_COOLDOWN = 0.05
local FLINCH_SUB_COOLDOWN = 0.25
local FLINCH_SEND_COOLDOWN = 0.15
local MIN_FLINCH_DAMAGE = 1
local MAX_FLINCH_DAMAGE = 100
local NON_DIR_DMG_MASK = bit.bor(
	DMG_FALL,
	DMG_DROWN,
	DMG_POISON,
	DMG_RADIATION,
	DMG_BURN,
	DMG_ACID,
	DMG_NERVEGAS
)

local scratchYawAng = Angle(0, 0, 0)
local nextCfgNet = {}
local nextAnyCfgNet = {}
local cfgReqSeq = {}
local nextFlinchSubNet = {}
local nextMuzzleSubNet = {}
local nextFlinchSend = {}
local lastFlinchDmg = {}
local flinchSubscribers = {}
local muzzleAimSubscribers = {}

function I.IsMuzzleAimSubscribed(ply)
	return muzzleAimSubscribers[ply] == true
end

local function cleanupPlayer(ply)
	nextCfgNet[ply] = nil
	nextAnyCfgNet[ply] = nil
	cfgReqSeq[ply] = nil
	nextFlinchSubNet[ply] = nil
	nextMuzzleSubNet[ply] = nil
	nextFlinchSend[ply] = nil
	lastFlinchDmg[ply] = nil
	flinchSubscribers[ply] = nil
	muzzleAimSubscribers[ply] = nil
end

hook.Add("PlayerDisconnected", "IC2_NetCleanup", cleanupPlayer)

hook.Add("OnReloaded", "IC2_FlinchResyncBroadcast", function()
	net.Start(NET.FLINCH_RESYNC)
	net.Broadcast()
end)

local function applyServerConVarValue(valType, spec, rawValue)
	if valType == SV_CVAR_TYPES.bool then
		spec.cvar:SetBool(rawValue)
	elseif valType == SV_CVAR_TYPES.int then
		if spec.min ~= nil then rawValue = math_max(rawValue, spec.min) end
		if spec.max ~= nil then rawValue = math_min(rawValue, spec.max) end
		spec.cvar:SetInt(math_Round(rawValue))
	elseif valType == SV_CVAR_TYPES.float then
		if spec.min ~= nil then rawValue = math_max(rawValue, spec.min) end
		if spec.max ~= nil then rawValue = math_min(rawValue, spec.max) end
		spec.cvar:SetFloat(rawValue)
	end
end

net.Receive(NET.SET_SV_CVAR, function(_, ply)
	if not IsValid(ply) then return end

	local name = net.ReadString()
	if #name == 0 or #name > MAX_CVAR_NAME_LEN then return end

	local valType = net.ReadUInt(2)
	local spec = SV_CVAR_BY_NAME[name]
	if not spec or not spec.cvar then return end

	local expectedType = SV_CVAR_TYPES[spec.type]
	if valType ~= expectedType then return end

	-- Rate-limit validated requests (global + per-name) BEFORE async CAMI lookup
	local now = CurTime()
	if (nextAnyCfgNet[ply] or 0) > now then return end
	local perPly = nextCfgNet[ply]
	if not perPly then
		perPly = {}
		nextCfgNet[ply] = perPly
	end
	if (perPly[name] or 0) > now then return end
	nextAnyCfgNet[ply] = now + CFG_COOLDOWN
	perPly[name] = now + CFG_COOLDOWN

	local rawValue
	if valType == SV_CVAR_TYPES.bool then
		rawValue = net.ReadBool()
	elseif valType == SV_CVAR_TYPES.int then
		rawValue = net.ReadInt(32)
	elseif valType == SV_CVAR_TYPES.float then
		rawValue = net.ReadFloat()
		if not isFiniteNumber(rawValue) then return end
	end

	local seqTbl = cfgReqSeq[ply]
	if not seqTbl then
		seqTbl = {}
		cfgReqSeq[ply] = seqTbl
	end
	local seq = (seqTbl[name] or 0) + 1
	seqTbl[name] = seq

	checkAdminAccess(ply, function(hasAccess)
		if not hasAccess or not IsValid(ply) then return end
		local curSeqTbl = cfgReqSeq[ply]
		if not curSeqTbl or curSeqTbl[name] ~= seq then return end
		applyServerConVarValue(valType, spec, rawValue)
	end)
end)

net.Receive(NET.SET_FLINCH_SUB, function(_, ply)
	if not IsValid(ply) then return end

	local now = CurTime()
	if (nextFlinchSubNet[ply] or 0) > now then return end
	nextFlinchSubNet[ply] = now + FLINCH_SUB_COOLDOWN

	local enabled = net.ReadBool()
	flinchSubscribers[ply] = enabled and true or nil
end)

net.Receive(NET.SET_MUZZLE_AIM_SUB, function(_, ply)
	if not IsValid(ply) then return end

	local now = CurTime()
	if (nextMuzzleSubNet[ply] or 0) > now then return end
	nextMuzzleSubNet[ply] = now + FLINCH_SUB_COOLDOWN

	local enabled = net.ReadBool()
	muzzleAimSubscribers[ply] = enabled and true or nil
end)

local function resolveDamageSourcePos(ent, dmg)
	local srcEnt = dmg:GetInflictor()
	if not IsValid(srcEnt) or srcEnt == ent or srcEnt:IsWeapon() then
		srcEnt = dmg:GetAttacker()
	end

	if IsValid(srcEnt) and srcEnt ~= ent and not srcEnt:IsWorld() then
		return srcEnt:WorldSpaceCenter()
	end

	if dmg:IsExplosionDamage() or srcEnt == ent then
		local repPos = dmg:GetReportedPosition()
		if repPos and not repPos:IsZero() then
			return repPos
		end
	end

	return dmg:GetDamagePosition()
end

hook.Add("PostEntityTakeDamage", "IC2_DirectionalFlinch", function(ent, dmg, took)
	if not took or not IsValid(ent) or not ent:IsPlayer() or not ent:Alive() then return end
	if ent:InVehicle() or ent:GetObserverMode() ~= OBS_MODE_NONE then return end
	if flinchSubscribers[ent] ~= true then return end
	if not SV_CVARS.enable.cvar:GetBool() then return end

	local amount = dmg:GetDamage()
	if not isFiniteNumber(amount) or amount < MIN_FLINCH_DAMAGE then return end

	local now = CurTime()
	local prevDmg = lastFlinchDmg[ent] or 0
	local isMuchStronger = amount >= 15 and amount >= prevDmg * 2
	if (nextFlinchSend[ent] or 0) > now and not isMuchStronger then return end
	nextFlinchSend[ent] = now + FLINCH_SEND_COOLDOWN
	lastFlinchDmg[ent] = amount

	local dirFwd, dirRight = 0, 0
	if bit_band(dmg:GetDamageType(), NON_DIR_DMG_MASK) == 0 then
		local sourcePos = resolveDamageSourcePos(ent, dmg)
		if sourcePos
			and isFiniteNumber(sourcePos.x)
			and isFiniteNumber(sourcePos.y)
			and isFiniteNumber(sourcePos.z)
			and not sourcePos:IsZero() then
			local delta = sourcePos - ent:EyePos()
			delta.z = 0
			local lenSqr = delta:LengthSqr()
			if isFiniteNumber(lenSqr) and lenSqr > 1 then
				delta:Normalize()
				scratchYawAng.y = ent:EyeAngles().y
				local f = delta:Dot(scratchYawAng:Forward())
				local r = delta:Dot(scratchYawAng:Right())
				if isFiniteNumber(f) and isFiniteNumber(r) then
					dirFwd = f
					dirRight = r
				end
			end
		end
	end

	net.Start(NET.FLINCH, false)
		net.WriteFloat(math_Clamp(amount, 0, MAX_FLINCH_DAMAGE))
		net.WriteInt(math_Clamp(math_Round(dirFwd * 127), -127, 127), 8)
		net.WriteInt(math_Clamp(math_Round(dirRight * 127), -127, 127), 8)
	net.Send(ent)
end)
