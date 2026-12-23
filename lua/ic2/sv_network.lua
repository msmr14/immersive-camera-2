local I = IC2._I
local NET = I.NET
local SV_CVARS = I.SV_CVARS
local SV_CVAR_BY_NAME = I.SV_CVAR_BY_NAME
local SV_CVAR_TYPES = I.SV_CVAR_TYPES

util.AddNetworkString(NET.FLINCH)
util.AddNetworkString(NET.SET_SV_CVAR)
util.AddNetworkString(NET.SET_FLINCH_SUB)

local IsValid = IsValid
local CurTime = CurTime
local math_Clamp = math.Clamp
local math_Round = math.Round
local math_huge = math.huge

local NET_COOLDOWN = 0.05

local nextCfgNet = {}
local nextFlinchSubNet = {}
local nextFlinchSend = {}
local flinchSubscribers = {}

local function isFiniteNumber(val)
	return val == val and val ~= math_huge and val ~= -math_huge
end

hook.Add("PlayerDisconnected", "IC2_NetCleanup", function(ply)
	nextCfgNet[ply] = nil
	nextFlinchSubNet[ply] = nil
	nextFlinchSend[ply] = nil
	flinchSubscribers[ply] = nil
end)

net.Receive(NET.SET_SV_CVAR, function(_, ply)
	if not IsValid(ply) or not (ply:IsSuperAdmin() or ply:IsListenServerHost()) then return end

	local now = CurTime()
	if (nextCfgNet[ply] or 0) > now then return end
	nextCfgNet[ply] = now + NET_COOLDOWN

	local name = net.ReadString()
	local valType = net.ReadUInt(2)
	local spec = SV_CVAR_BY_NAME[name]
	if not spec then return end

	local expectedType = SV_CVAR_TYPES[spec.type]
	if valType ~= expectedType then return end

	if valType == SV_CVAR_TYPES.bool then
		spec.cvar:SetBool(net.ReadBool())
	elseif valType == SV_CVAR_TYPES.int then
		local val = net.ReadInt(32)
		if not isFiniteNumber(val) then return end
		if spec.min ~= nil and spec.max ~= nil then
			val = math_Clamp(val, spec.min, spec.max)
		end
		spec.cvar:SetInt(math_Round(val))
	elseif valType == SV_CVAR_TYPES.float then
		local val = net.ReadFloat()
		if not isFiniteNumber(val) then return end
		if spec.min ~= nil and spec.max ~= nil then
			val = math_Clamp(val, spec.min, spec.max)
		end
		spec.cvar:SetFloat(val)
	end
end)

net.Receive(NET.SET_FLINCH_SUB, function(_, ply)
	if not IsValid(ply) then return end

	local now = CurTime()
	if (nextFlinchSubNet[ply] or 0) > now then return end
	nextFlinchSubNet[ply] = now + NET_COOLDOWN

	local enabled = net.ReadBool()
	flinchSubscribers[ply] = enabled and true or nil
end)

hook.Add("PostEntityTakeDamage", "IC2_DirectionalFlinch", function(ent, dmg, took)
	if not took or not IsValid(ent) or not ent:IsPlayer() or not ent:Alive() then return end
	if flinchSubscribers[ent] ~= true then return end
	if not SV_CVARS.enable.cvar:GetBool() then return end

	local amount = dmg:GetDamage()
	if amount <= 0 then return end

	local now = CurTime()
	if (nextFlinchSend[ent] or 0) > now then return end
	nextFlinchSend[ent] = now + NET_COOLDOWN

	local eyePos = ent:EyePos()
	local eyeAng = ent:EyeAngles()

	-- Prefer shooter/inflictor origin so limb hits still resolve horizontal direction accurately
	local srcEnt = dmg:GetInflictor()
	if not IsValid(srcEnt) or srcEnt == ent or srcEnt:IsWeapon() then
		srcEnt = dmg:GetAttacker()
	end

	local sourcePos
	if IsValid(srcEnt) and srcEnt ~= ent and not srcEnt:IsWorld() then
		sourcePos = srcEnt:WorldSpaceCenter()
	else
		sourcePos = dmg:GetDamagePosition()
	end

	local dirFwd, dirRight = 0, 0
	if sourcePos and not sourcePos:IsZero() then
		local delta = sourcePos - eyePos
		delta.z = 0
		if delta:LengthSqr() > 1 then
			delta:Normalize()

			local fwd = eyeAng:Forward()
			fwd.z = 0
			if fwd:LengthSqr() > 0.001 then
				fwd:Normalize()
			end

			local rgt = eyeAng:Right()
			rgt.z = 0
			if rgt:LengthSqr() > 0.001 then
				rgt:Normalize()
			end

			dirFwd = delta:Dot(fwd)
			dirRight = delta:Dot(rgt)
		end
	end

	net.Start(NET.FLINCH, true)
		net.WriteFloat(math_Clamp(amount, 0, 100))
		net.WriteInt(math_Clamp(math_Round(dirFwd * 127), -127, 127), 8)
		net.WriteInt(math_Clamp(math_Round(dirRight * 127), -127, 127), 8)
	net.Send(ent)
end)
