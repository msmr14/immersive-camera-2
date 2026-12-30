AddCSLuaFile()

local function getSharedConVar(key, name)
	local internal = IC2 and IC2._I
	if istable(internal) and istable(internal.SV_CVARS) then
		local spec = internal.SV_CVARS[key]
		if istable(spec) and spec.cvar then
			return spec.cvar
		end
	end

	return GetConVar(name)
end

local CV_MAX_MASS = getSharedConVar("hands_max_mass", "sv_ic2_hands_max_mass")
local CV_LOADOUT = getSharedConVar("hands_loadout", "sv_ic2_hands_loadout")
local CV_ALLOW_PUSH = getSharedConVar("hands_allow_push", "sv_ic2_hands_allow_push")
local CV_ALLOW_COMBAT = getSharedConVar("hands_allow_combat", "sv_ic2_hands_allow_combat")
local CV_DOOR_KICK = getSharedConVar("hands_door_kick", "sv_ic2_hands_door_kick")
local CV_PUSH_SCALE = GetConVar("phys_pushscale")

local CurTime = CurTime
local FrameTime = FrameTime
local Lerp = Lerp
local IsValid = IsValid
local Vector = Vector
local DamageInfo = DamageInfo
local SuppressHostEvents = SuppressHostEvents
local IsFirstTimePredicted = IsFirstTimePredicted
local ErrorNoHalt = ErrorNoHalt
local istable = istable
local pairs = pairs
local pcall = pcall

local bit_band = bit.band
local math_abs = math.abs
local math_random = math.random
local math_floor = math.floor
local math_max = math.max
local math_min = math.min
local math_exp = math.exp
local math_Clamp = math.Clamp
local math_Round = math.Round

local util_TraceLine = util.TraceLine
local util_TraceHull = util.TraceHull
local util_SharedRandom = util.SharedRandom
local engine_TickInterval = engine.TickInterval

local SWEP_CLASS = "ic2_hands"

local ATTACK_LEFT = 0
local ATTACK_RIGHT = 1
local ATTACK_UPPERCUT = 2

local DEFAULT_MAX_MASS = 150
local MAX_RELEASE_SPEED = 240
local MAX_TOSS_SPEED = 280
local MAX_SHOVE_SPEED = 280
local MAX_CONSTRAINED_ENTITIES = 16
local MASS_RECHECK_INTERVAL = 0.25
local MASS_SYNC_EPSILON = 0.1
local RAGDOLL_MASS_MULT = 1.6
local TOSS_SAFE_SPEED_SQR = 180 * 180
local TOSS_MIN_DURATION = 0.25
local COL_EXPAND_MARGIN = 4
local COL_RESTORE_FAST_INTERVAL = 0.1
local COL_RESTORE_BACKOFF_INTERVAL = 0.5
local COL_RESTORE_BACKOFF_AFTER = 20

local SF_FUNC_DOOR_USE_OPENS = 256
local SF_DOOR_START_LOCKED = 2048
local SF_PROP_DOOR_IGNORE_USE = 32768

local BOUNDS_MIN = Vector(-6, -6, -6)
local BOUNDS_MAX = Vector(6, 6, 6)
local TRACE_RAY_OUT = {}
local TRACE_BOX_OUT = {}
local TRACE_RAY = {mask = MASK_SHOT_HULL, output = TRACE_RAY_OUT}
local TRACE_BOX = {mask = MASK_SHOT_HULL, mins = BOUNDS_MIN, maxs = BOUNDS_MAX, output = TRACE_BOX_OUT}

local VALID_OBJECT_CLASSES = {
	["prop_ragdoll"] = true,
	["prop_physics"] = true,
	["prop_physics_multiplayer"] = true,
	["prop_physics_override"] = true,
}

local DO_NOT_DRAG_CLASSES = {
	["func_breakable"] = true,
	["func_breakable_surf"] = true,
	["prop_door_rotating"] = true,
	["func_door_rotating"] = true,
	["func_door"] = true,
	["gmod_sent_vehicle_fphysics_wheel"] = true,
}

local ROTATING_DOOR_CLASSES = {
	["prop_door_rotating"] = true,
	["func_door_rotating"] = true,
}

local FLESH_MATERIALS = {
	[MAT_FLESH] = true,
	[MAT_ALIENFLESH] = true,
	[MAT_ANTLION] = true,
	[MAT_BLOODYFLESH] = true,
}

local SOUND_SWING = Sound("WeaponFrag.Throw")
local SOUND_STRIKE = Sound("Flesh.ImpactHard")
local SOUND_DOOR_LOCKED = Sound("doors/door_locked2.wav")
local SOUND_DOOR_THUD = Sound("doors/wood_stop1.wav")
local SOUND_DOOR_KNOCK = {
	Sound("physics/wood/wood_crate_impact_hard2.wav"),
	Sound("physics/wood/wood_crate_impact_hard3.wav"),
}
local SOUND_SCRAPE_SOUNDS = {
	Sound("physics/wood/wood_box_impact_soft1.wav"),
	Sound("physics/wood/wood_box_impact_soft2.wav"),
	Sound("physics/wood/wood_box_impact_soft3.wav"),
}
local SOUND_HEAVY_LIFT = {
	Sound("physics/body/body_medium_impact_soft1.wav"),
	Sound("physics/body/body_medium_impact_soft2.wav"),
	Sound("physics/body/body_medium_impact_soft3.wav"),
}

local activeCarry = nil
if SERVER then
	IC2 = IC2 or {}
	IC2._I = IC2._I or {}
	activeCarry = IC2._I._ActiveCarry or {}
	IC2._I._ActiveCarry = activeCarry
end

local function isFiniteNum(v)
	return isnumber(v) and v == v and v ~= math.huge and v ~= -math.huge
end

local function getMaxCarryMass()
	local val = CV_MAX_MASS and CV_MAX_MASS:GetFloat() or DEFAULT_MAX_MASS
	if not isFiniteNum(val) then return DEFAULT_MAX_MASS end

	return math_Clamp(val, 10, 500)
end

local function sharedRandInt(key, minVal, maxVal, seed)
	return math_Clamp(math_floor(util_SharedRandom(key, minVal, maxVal + 1, seed or 0)), minVal, maxVal)
end

local function getTotalPhysicsMass(ent)
	local total = 0
	local count = ent:GetPhysicsObjectCount()
	local validCount = 0
	for i = 0, count - 1 do
		local p = ent:GetPhysicsObjectNum(i)
		if IsValid(p) then
			local m = p:GetMass()
			if not isFiniteNum(m) or m <= 0 then
				return math.huge
			end
			total = total + m
			validCount = validCount + 1
		end
	end

	return validCount > 0 and total or math.huge
end

local function wakeSleepingPhysicsObjects(ent)
	local count = ent:GetPhysicsObjectCount()
	for i = 0, count - 1 do
		local p = ent:GetPhysicsObjectNum(i)
		if IsValid(p) and p:IsAsleep() then
			p:Wake()
		end
	end
end

local function collectConstrainedGroup(rootEnt, outList)
	local count = 1
	outList[1] = rootEnt

	if not SERVER or not constraint.HasConstraints(rootEnt) then
		return count, true
	end

	local linked = constraint.GetAllConstrainedEntities(rootEnt)
	if not linked then return count, true end

	for ent in pairs(linked) do
		if ent ~= rootEnt and IsValid(ent) then
			if count >= MAX_CONSTRAINED_ENTITIES then
				return count, false
			end
			count = count + 1
			outList[count] = ent
		end
	end

	return count, true
end

SWEP.PrintName = "Hands"
SWEP.Author = "Immersive Camera 2"
SWEP.Instructions = "LMB: Drag / Point | Shift+LMB: Shove | RMB: Knock / Toss | R: Combat Mode"
SWEP.Category = "Immersive Camera 2"
SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.Slot = 0
SWEP.SlotPos = 1

SWEP.ViewModel = "models/weapons/c_arms.mdl"
SWEP.WorldModel = ""
SWEP.UseHands = true

SWEP.HoldType = "normal"
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = false
SWEP.SwayScale = 2.0
SWEP.BobScale = 2.0
SWEP.IconOverride = "entities/weapon_fists.png"

SWEP.IsIC2Hands = true
SWEP.IC2_DisableADSCheck = true
SWEP.IsAlwaysRaised = true
SWEP.FireWhenLowered = true

SWEP.Primary = {
	ClipSize = -1,
	DefaultClip = -1,
	Automatic = true,
	Ammo = "none",
}

SWEP.Secondary = {
	ClipSize = -1,
	DefaultClip = -1,
	Automatic = true,
	Ammo = "none",
}

SWEP.SwingSound = SOUND_SWING
SWEP.HitSound = SOUND_STRIKE

SWEP.ReachDistance = 100
SWEP.HitDistance = 52
SWEP.HitDelay = 0.2
SWEP.HitForceScale = 75
SWEP.MaxImpulseMass = 85
SWEP.SwingCooldown = 0.72
SWEP.ComboCount = 2
SWEP.ComboResetTime = 0.65
SWEP.FatigueStrikes = 6
SWEP.FatiguePenalty = 0.22

SWEP.HitDamage = {8, 12}
SWEP.ComboDamage = {14, 24}

function SWEP:SetupDataTables()
	self:NetworkVar("Float", 0, "IdleTimestamp")
	self:NetworkVar("Float", 1, "MeleeTimestamp")
	self:NetworkVar("Float", 2, "ModeSwitchTimestamp")
	self:NetworkVar("Float", 3, "CarriedMass")

	self:NetworkVar("Int", 0, "ComboStreak")
	self:NetworkVar("Int", 1, "ConsecutiveStrikes")
	self:NetworkVar("Int", 2, "PendingAttackType")

	self:NetworkVar("Bool", 0, "CombatState")
	self:NetworkVar("Bool", 1, "WaitAttackRelease")

	self:NetworkVar("Entity", 0, "CarriedEntity")
end

function SWEP:Initialize()
	self:SetHoldType(self.HoldType)
	self:SetCombatState(false)
	self:SetWaitAttackRelease(false)
	self:SetComboStreak(0)
	self:SetConsecutiveStrikes(0)
	self:SetPendingAttackType(ATTACK_LEFT)
	self:SetModeSwitchTimestamp(0)
	self:SetMeleeTimestamp(0)
	self:SetIdleTimestamp(0)
	self:SetCarriedEntity(NULL)
	self:SetCarriedMass(0)
end

function SWEP:PlayVMSequence(seqName)
	local ply = self:GetOwner()
	if not IsValid(ply) then return end

	local vm = ply:GetViewModel()
	if not IsValid(vm) then return end

	local seq = vm:LookupSequence(seqName)
	if not seq or seq < 0 then return end

	vm:SendViewModelMatchingSequence(seq)
	local rate = vm:GetPlaybackRate()
	if rate <= 0 then rate = 1 end
	self:SetIdleTimestamp(CurTime() + vm:SequenceDuration(seq) / rate)
end

function SWEP:Deploy()
	self:SetMeleeTimestamp(0)
	self:SetComboStreak(0)
	self:SetWaitAttackRelease(false)

	local now = CurTime()
	self:SetNextPrimaryFire(now + 0.15)
	self:SetNextSecondaryFire(now + 0.15)
	self:SyncHoldType()

	local ply = self:GetOwner()
	if IsValid(ply) then
		local vm = ply:GetViewModel()
		if IsValid(vm) then vm:SetPlaybackRate(1) end
		if self:GetCombatState() then
			self:PlayVMSequence("fists_draw")
		end
	end

	return true
end

function SWEP:Holster()
	self:SetMeleeTimestamp(0)
	self:SetWaitAttackRelease(false)
	if SERVER then
		self:ReleaseObject(false)
	end

	return true
end

function SWEP:OnRemove()
	if SERVER then
		self:ReleaseObject(false)
		activeCarry[self] = nil
	end
end

function SWEP:OwnerChanged()
	if SERVER then
		self:SetMeleeTimestamp(0)
		self:ReleaseObject(false)
	end
end

function SWEP:SetGripSafe(grip)
	if self:GetHoldType() ~= grip then
		self:SetHoldType(grip)
	end
end

function SWEP:SyncHoldType()
	if self:GetCombatState() then
		self:SetGripSafe("fist")
		return
	end

	local ply = self:GetOwner()
	if IsValid(self:GetCarriedEntity()) then
		self:SetGripSafe((IsValid(ply) and ply:InVehicle()) and "pistol" or "magic")
		return
	end

	if IsValid(ply) and ply:KeyDown(IN_ATTACK) then
		self:SetGripSafe("pistol")
		return
	end

	self:SetGripSafe("normal")
end

function SWEP:Reload()
	if not IsFirstTimePredicted() then return end

	local now = CurTime()
	if now < self:GetModeSwitchTimestamp() then return end
	self:SetModeSwitchTimestamp(now + 0.45)

	local toggled = not self:GetCombatState()
	self:SetCombatState(toggled)
	self:SetMeleeTimestamp(0)
	self:SetComboStreak(0)
	self:SetWaitAttackRelease(false)

	if SERVER then
		self:ReleaseObject(false)
	end

	self:SyncHoldType()

	if toggled then
		self:PlayVMSequence("fists_draw")
	end
end

if SERVER then
	local function isAnyPlayerIntersecting(ent)
		local entMins, entMaxs = ent:WorldSpaceAABB()
		local eMinX = entMins.x - COL_EXPAND_MARGIN
		local eMinY = entMins.y - COL_EXPAND_MARGIN
		local eMinZ = entMins.z - COL_EXPAND_MARGIN
		local eMaxX = entMaxs.x + COL_EXPAND_MARGIN
		local eMaxY = entMaxs.y + COL_EXPAND_MARGIN
		local eMaxZ = entMaxs.z + COL_EXPAND_MARGIN

		for _, ply in player.Iterator() do
			if IsValid(ply) and ply:Alive() and not ply:InVehicle()
				and ply:GetObserverMode() == OBS_MODE_NONE then
				local plyPos = ply:GetPos()
				local pMins, pMaxs
				if ply:Crouching() then
					pMins, pMaxs = ply:GetHullDuck()
				else
					pMins, pMaxs = ply:GetHull()
				end

				local overlapX = plyPos.x + pMaxs.x >= eMinX and plyPos.x + pMins.x <= eMaxX
				local overlapY = plyPos.y + pMaxs.y >= eMinY and plyPos.y + pMins.y <= eMaxY
				local overlapZ = plyPos.z + pMaxs.z >= eMinZ and plyPos.z + pMins.z <= eMaxZ
				if overlapX and overlapY and overlapZ then
					return true
				end
			end
		end

		return false
	end

	local function isPropMovingFast(ent)
		local phys = ent:GetPhysicsObject()
		return IsValid(phys) and phys:GetVelocity():LengthSqr() > TOSS_SAFE_SPEED_SQR
	end

	local function scheduleCollisionRestore(ent, timerID, isToss, releaseTime, attempts, slowMode)
		local interval = slowMode and COL_RESTORE_BACKOFF_INTERVAL or COL_RESTORE_FAST_INTERVAL
		timer.Create(timerID, interval, 1, function()
			if not IsValid(ent) or ent._IC2_SavedColGroup == nil then return end
			if ent._IC2_HeldBy and IsValid(ent._IC2_HeldBy) then return end

			local nextAttempts = attempts + 1
			local blocked = false
			if isToss and ((CurTime() - releaseTime) < TOSS_MIN_DURATION or isPropMovingFast(ent)) then
				blocked = true
			end
			if not blocked and isAnyPlayerIntersecting(ent) then
				blocked = true
			end

			if blocked then
				local useSlow = nextAttempts >= COL_RESTORE_BACKOFF_AFTER
				scheduleCollisionRestore(ent, timerID, isToss, releaseTime, nextAttempts, useSlow)
				return
			end

			if ent:GetCollisionGroup() == COLLISION_GROUP_WEAPON then
				ent:SetCollisionGroup(ent._IC2_SavedColGroup)
			end
			ent._IC2_SavedColGroup = nil
		end)
	end

	local function restoreCollisionSafe(ent, isToss)
		if not IsValid(ent) then return end
		local saved = ent._IC2_SavedColGroup
		if saved == nil then return end
		if ent._IC2_HeldBy and IsValid(ent._IC2_HeldBy) then return end

		if not isToss and not isAnyPlayerIntersecting(ent) then
			if ent:GetCollisionGroup() == COLLISION_GROUP_WEAPON then
				ent:SetCollisionGroup(saved)
			end
			ent._IC2_SavedColGroup = nil
			return
		end

		local timerID = "IC2Hands_ColRestore_" .. ent:EntIndex()
		scheduleCollisionRestore(ent, timerID, isToss, CurTime(), 0, false)
	end

	SWEP._RestoreCollisionSafe = restoreCollisionSafe
end

function SWEP:IsStandingOnEntity(ply, ent, cachedGroup, cachedCount)
	local ground = ply:GetGroundEntity()
	if ground == ent then return true end
	if ent:GetClass() == "prop_ragdoll" then return false end

	if SERVER and IsValid(ground) and not ground:IsWorld() then
		if cachedGroup then
			for i = 1, cachedCount do
				if cachedGroup[i] == ground then return true end
			end
		elseif constraint.HasConstraints(ent) then
			local linked = constraint.GetAllConstrainedEntities(ent)
			if linked and linked[ground] then return true end
		end
	end

	local entMins, entMaxs = ent:WorldSpaceAABB()
	local plyPos = ply:GetPos()
	local plyMins, plyMaxs = ply:OBBMins(), ply:OBBMaxs()

	local withinX = plyPos.x + plyMaxs.x >= entMins.x - 4 and plyPos.x + plyMins.x <= entMaxs.x + 4
	local withinY = plyPos.y + plyMaxs.y >= entMins.y - 4 and plyPos.y + plyMins.y <= entMaxs.y + 4
	local underFeet = plyPos.z >= entMaxs.z - 6 and plyPos.z <= entMaxs.z + 14

	return withinX and withinY and underFeet
end

local function isEntityAllowedByProtection(ply, ent, isRagdoll)
	if ent._IC2_HeldBy and IsValid(ent._IC2_HeldBy) then
		return false
	end

	if isRagdoll then
		if ent.CPPICanPhysgun and not ent:CPPICanPhysgun(ply) then return false end
		return hook.Run("PhysgunPickup", ply, ent) ~= false
	end

	if ent.CPPICanPickup and not ent:CPPICanPickup(ply) then return false end
	if hook.Run("AllowPlayerPickup", ply, ent) == false then return false end
	if not ent.CPPICanPickup and ent.CPPICanPhysgun and not ent:CPPICanPhysgun(ply) then
		return false
	end

	return true
end

local function isConstrainedMemberValid(ply, selfWep, gEnt)
	local gClass = gEnt:GetClass()
	if not VALID_OBJECT_CLASSES[gClass] or gClass == "prop_ragdoll" then
		return false
	end
	if DO_NOT_DRAG_CLASSES[gClass] then return false end
	if gEnt:GetMoveType() ~= MOVETYPE_VPHYSICS or gEnt:IsFlagSet(FL_DONTTOUCH) then
		return false
	end
	if SERVER and gEnt:IsPlayerHolding() then return false end

	local holder = gEnt._IC2_HeldBy
	if holder and IsValid(holder) and holder ~= selfWep then return false end
	local gPhys = gEnt:GetPhysicsObject()
	if not IsValid(gPhys) or not gPhys:IsMoveable() or not gPhys:IsMotionEnabled() then
		return false
	end
	if not isFiniteNum(gPhys:GetMass()) then return false end

	return isEntityAllowedByProtection(ply, gEnt, false)
end

local function clampEntityVelocities(ent, maxSpeed)
	local count = ent:GetPhysicsObjectCount()
	for i = 0, count - 1 do
		local p = ent:GetPhysicsObjectNum(i)
		if IsValid(p) then
			local v = p:GetVelocity()
			local spd = v:Length()
			if spd > maxSpeed then
				p:SetVelocity(v * (maxSpeed / spd))
			end
		end
	end
end

local function applyHeldColGroup(gEnt, selfWep, isRagdoll)
	gEnt._IC2_HeldBy = selfWep
	timer.Remove("IC2Hands_ColRestore_" .. gEnt:EntIndex())
	if isRagdoll then return end

	local curCol = gEnt:GetCollisionGroup()
	if curCol == COLLISION_GROUP_NONE
		or curCol == COLLISION_GROUP_INTERACTIVE
		or curCol == COLLISION_GROUP_BREAKABLE_GLASS then
		gEnt._IC2_SavedColGroup = curCol
		gEnt:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	end
end

function SWEP:IsEligibleForPickup(ent, physBone)
	if not IsValid(ent) then return false end
	if ent:IsWorld() or ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() or ent:IsVehicle() or ent:IsWeapon() then
		return false
	end
	if ent:GetMoveType() ~= MOVETYPE_VPHYSICS then return false end
	if ent:IsFlagSet(FL_DONTTOUCH) then return false end

	local class = ent:GetClass()
	if DO_NOT_DRAG_CLASSES[class] then return false end
	if not VALID_OBJECT_CLASSES[class] and ent.IsLoot ~= true and ent.CanPickup ~= true then
		return false
	end

	local ply = self:GetOwner()
	if not IsValid(ply) or self:IsStandingOnEntity(ply, ent) then return false end
	if not SERVER then return true end
	if ent:IsConstraint() or ent:IsPlayerHolding() then return false end

	local holder = ent._IC2_HeldBy
	if holder and IsValid(holder) and holder ~= self then return false end

	local phys = ent:GetPhysicsObjectNum(physBone or 0)
	if not IsValid(phys) then phys = ent:GetPhysicsObject() end
	if not IsValid(phys) or not phys:IsMoveable() or not phys:IsMotionEnabled() then
		return false
	end

	local isRagdoll = class == "prop_ragdoll"
	local maxMass = getMaxCarryMass()
	if isRagdoll then
		if getTotalPhysicsMass(ent) > maxMass * RAGDOLL_MASS_MULT then return false end
		local pCount = ent:GetPhysicsObjectCount()
		for i = 0, pCount - 1 do
			local p = ent:GetPhysicsObjectNum(i)
			if IsValid(p) and (not p:IsMoveable() or not p:IsMotionEnabled()) then
				return false
			end
		end
		local rGroup = {}
		local rCount, rComplete = collectConstrainedGroup(ent, rGroup)
		if not rComplete then return false end
		local rTotalMass = 0
		for i = 1, rCount do
			if i > 1 and not isConstrainedMemberValid(ply, self, rGroup[i]) then
				return false
			end
			rTotalMass = rTotalMass + getTotalPhysicsMass(rGroup[i])
		end
		if rTotalMass > maxMass * RAGDOLL_MASS_MULT then return false end
		return isEntityAllowedByProtection(ply, ent, true)
	end

	local group = {}
	local groupCount, complete = collectConstrainedGroup(ent, group)
	if not complete then return false end

	local totalMass = 0
	for i = 1, groupCount do
		local gEnt = group[i]
		if i > 1 and not isConstrainedMemberValid(ply, self, gEnt) then
			return false
		end
		totalMass = totalMass + getTotalPhysicsMass(gEnt)
	end
	if totalMass > maxMass then return false end

	return isEntityAllowedByProtection(ply, ent, false)
end

function SWEP:GetCarrying()
	local ent = self:GetCarriedEntity()
	return IsValid(ent) and ent or nil
end

function SWEP:SyncCarriedMass(mass)
	local rounded = math_Round(mass, 1)
	if math_abs(self:GetCarriedMass() - rounded) > MASS_SYNC_EPSILON then
		self:SetCarriedMass(rounded)
	end
end

function SWEP:GrabObject(ent, boneIndex, impactPos, dist, preValidated)
	if not SERVER then return false end

	if self.HeldEntity ~= nil or self.HeldGroup ~= nil then
		self:ReleaseObject(false)
	end

	local ply = self:GetOwner()
	if not IsValid(ent) or not IsValid(ply) then return false end

	local phys = ent:GetPhysicsObjectNum(boneIndex or 0)
	if not IsValid(phys) then phys = ent:GetPhysicsObject() end
	if not IsValid(phys) or not isFiniteNum(phys:GetMass()) then return false end

	local isRagdoll = ent:GetClass() == "prop_ragdoll"
	if isRagdoll and not preValidated and not isEntityAllowedByProtection(ply, ent, true) then
		return false
	end

	local group = {}
	local groupCount, complete = collectConstrainedGroup(ent, group)
	if not complete then return false end

	local totalMass = 0
	for i = 1, groupCount do
		local gEnt = group[i]
		if i > 1 and not preValidated and not isConstrainedMemberValid(ply, self, gEnt) then
			return false
		end
		totalMass = totalMass + getTotalPhysicsMass(gEnt)
	end

	self.HeldEntity = ent
	self.HeldOwner = ply
	self.HeldGroup = group
	self.HeldGroupCount = groupCount
	self.HeldBone = boneIndex or 0
	self.HeldPhysics = phys
	self.HeldIsRagdoll = isRagdoll
	self.HeldTotalMass = totalMass
	self.HeldDistance = isRagdoll and math_Clamp(dist or 64, 36, 86) or math_Clamp(dist or 52, 28, 82)
	self.HeldStartTime = CurTime()
	self.NextMassRecheck = CurTime() + MASS_RECHECK_INTERVAL
	self.LocalAnchor = impactPos and phys:WorldToLocal(impactPos) or Vector(0, 0, 0)

	for i = 1, groupCount do
		applyHeldColGroup(group[i], self, isRagdoll and i == 1)
	end

	activeCarry[self] = true

	if isRagdoll then
		wakeSleepingPhysicsObjects(ent)
	else
		phys:Wake()
	end

	self:SetCarriedEntity(ent)
	self:SyncCarriedMass(totalMass)
	self:SyncHoldType()

	if totalMass >= 35 then
		ply:EmitSound(SOUND_HEAVY_LIFT[math_random(1, #SOUND_HEAVY_LIFT)], 60, math_random(88, 98))
	end

	return true
end

function SWEP:ReleaseObject(tossForward)
	if not SERVER then return end

	activeCarry[self] = nil

	local ent = self.HeldEntity
	local group = self.HeldGroup
	local groupCount = self.HeldGroupCount or 0
	local phys = self.HeldPhysics
	local isRagdoll = self.HeldIsRagdoll
	local totalMass = self.HeldTotalMass or 1
	local origOwner = self.HeldOwner
	local ply = IsValid(origOwner) and origOwner or self:GetOwner()

	self.HeldEntity = nil
	self.HeldOwner = nil
	self.HeldGroup = nil
	self.HeldGroupCount = 0
	self.HeldBone = nil
	self.HeldPhysics = nil
	self.HeldIsRagdoll = nil
	self.HeldTotalMass = nil
	self.HeldDistance = nil
	self.LocalAnchor = nil

	self:SetCarriedEntity(NULL)
	self:SetCarriedMass(0)

	local didToss = false
	if IsValid(ent) then
		if isRagdoll then
			clampEntityVelocities(ent, MAX_RELEASE_SPEED)
		end

		if IsValid(phys) then
			local curVel = phys:GetVelocity()
			local spd = curVel:Length()
			if spd > MAX_RELEASE_SPEED then
				curVel = curVel * (MAX_RELEASE_SPEED / spd)
				phys:SetVelocity(curVel)
			end

			if tossForward and IsValid(ply) then
				didToss = true
				local aimDir = ply:GetAimVector()
				local massForThrow = isRagdoll and totalMass or math_max(totalMass, phys:GetMass())
				local throwSpd = math_Clamp(300 - massForThrow * 1.4, 110, MAX_RELEASE_SPEED)
				local targetVel = curVel + aimDir * throwSpd
				local targetSpd = targetVel:Length()
				if targetSpd > MAX_TOSS_SPEED then
					targetVel:Mul(MAX_TOSS_SPEED / targetSpd)
				end

				if isRagdoll then
					phys:ApplyForceCenter((targetVel - curVel) * math_max(phys:GetMass(), 1))
				else
					phys:SetVelocity(targetVel)
				end
			end
		end
	end

	if group then
		self:RestoreHeldGroup(group, groupCount, ent, didToss)
	end

	if isRagdoll and IsValid(ent) and IsValid(ply) then
		hook.Run("PhysgunDrop", ply, ent)
	end

	self:SyncHoldType()
end

function SWEP:RestoreHeldGroup(group, groupCount, mainEnt, didToss)
	for i = 1, groupCount do
		local gEnt = group[i]
		if IsValid(gEnt) then
			if gEnt._IC2_HeldBy == self then
				gEnt._IC2_HeldBy = nil
			end

			if gEnt ~= mainEnt then
				clampEntityVelocities(gEnt, MAX_RELEASE_SPEED)
			end

			if self._RestoreCollisionSafe then
				self._RestoreCollisionSafe(gEnt, didToss)
			end
		end
	end
end

function SWEP:SetCarrying(ent, boneIndex, impactPos, dist)
	if not SERVER then return false end
	if not self:IsEligibleForPickup(ent, boneIndex) then return false end

	return self:GrabObject(ent, boneIndex, impactPos, dist, true)
end

function SWEP:RecheckHeldMass(ent, maxMass)
	local ply = self:GetOwner()
	local isRagdoll = self.HeldIsRagdoll
	local effectiveMax = isRagdoll and (maxMass * RAGDOLL_MASS_MULT) or maxMass
	local freshGroup = {}
	local freshCount, complete = collectConstrainedGroup(ent, freshGroup)
	if not complete then return false end

	local oldSet = {}
	if self.HeldGroup then
		for i = 1, self.HeldGroupCount do
			local oldEnt = self.HeldGroup[i]
			if IsValid(oldEnt) then oldSet[oldEnt] = true end
		end
	end

	-- Two-phase validation: never mutate collision/ownership until every member and total mass pass
	local freshSet = {}
	local total = 0
	for i = 1, freshCount do
		local gEnt = freshGroup[i]
		freshSet[gEnt] = true
		if i > 1 and not isConstrainedMemberValid(ply, self, gEnt) then
			return false
		end
		total = total + getTotalPhysicsMass(gEnt)
	end
	if total > effectiveMax then return false end

	for i = 1, freshCount do
		local gEnt = freshGroup[i]
		if i > 1 and not oldSet[gEnt] then
			applyHeldColGroup(gEnt, self, false)
		end
	end

	for oldEnt in pairs(oldSet) do
		if not freshSet[oldEnt] and IsValid(oldEnt) then
			if oldEnt._IC2_HeldBy == self then oldEnt._IC2_HeldBy = nil end
			if self._RestoreCollisionSafe then
				self._RestoreCollisionSafe(oldEnt, false)
			end
		end
	end

	self.HeldGroup = freshGroup
	self.HeldGroupCount = freshCount
	self.HeldTotalMass = math_max(total, 1)
	self:SyncCarriedMass(self.HeldTotalMass)

	return true
end

function SWEP:MaintainObjectPhysics()
	if not SERVER then return end

	local ply = self:GetOwner()
	local ent = self.HeldEntity
	local phys = self.HeldPhysics

	if not IsValid(ply) or not ply:Alive() or not IsValid(ent) or not IsValid(phys) then
		self:ReleaseObject(false)
		return
	end

	local maxMass = getMaxCarryMass()
	local physMass = phys:GetMass()
	local invalidState = ent:IsPlayerHolding()
		or not phys:IsMoveable()
		or not phys:IsMotionEnabled()
		or not isFiniteNum(physMass)
		or (not self.HeldIsRagdoll and physMass > maxMass)
		or self:IsStandingOnEntity(ply, ent, self.HeldGroup, self.HeldGroupCount or 0)

	if invalidState then
		self:SetWaitAttackRelease(true)
		self:ReleaseObject(false)
		return
	end

	local now = CurTime()
	local tickDt = engine_TickInterval()
	local eyePos = ply:GetShootPos()
	local aimDir = ply:GetAimVector()
	local plyVel = ply:GetVelocity()

	if now >= (self.NextMassRecheck or 0) then
		self.NextMassRecheck = now + MASS_RECHECK_INTERVAL
		if not self:RecheckHeldMass(ent, maxMass) then
			self:SetWaitAttackRelease(true)
			self:ReleaseObject(false)
			return
		end
	end

	local dest = eyePos + aimDir * self.HeldDistance
	local anchorWorld = self.LocalAnchor and phys:LocalToWorld(self.LocalAnchor) or phys:GetPos()
	local offset = dest - anchorWorld

	if self.HeldIsRagdoll then
		wakeSleepingPhysicsObjects(ent)
		if offset:LengthSqr() > 15625 then
			self:SetWaitAttackRelease(true)
			self:ReleaseObject(false)
			return
		end

		local effTotal = math_Clamp(self.HeldTotalMass or 1, 4, 140)
		local boneMass = math_max(physMass, 1)
		local phVel = phys:GetVelocity()
		local impulse = offset * (effTotal * 36 * tickDt)

		if impulse.z > 0 and phVel.z < 0 then
			impulse.z = impulse.z * 1.75
		end

		local maxImp = math_min(effTotal * 2200 * tickDt, boneMass * 1800 * tickDt)
		local impLen = impulse:Length()
		if impLen > maxImp then
			impulse:Mul(maxImp / impLen)
		end

		phys:ApplyForceOffset(impulse, anchorWorld)

		local dampAlpha = 1 - math_exp(-10 * tickDt)
		local linDamp = math_min(boneMass * dampAlpha, effTotal * 4.5 * tickDt)
		phys:ApplyForceCenter(-(phVel - plyVel * 0.65) * linDamp)

		local angDamp = 1 - math_exp(-12 * tickDt)
		phys:AddAngleVelocity(phys:GetAngleVelocity() * -angDamp)
		clampEntityVelocities(ent, 650)
		return
	end

	if phys:IsAsleep() then phys:Wake() end
	if offset:LengthSqr() > 13225 then
		self:SetWaitAttackRelease(true)
		self:ReleaseObject(false)
		return
	end

	local needScrape = (self.NextContactSound or 0) < now
		and offset:LengthSqr() > 256
		and phys:GetVelocity():LengthSqr() > 4900
	if needScrape then
		self.NextContactSound = now + 0.65
		ent:EmitSound(SOUND_SCRAPE_SOUNDS[math_random(1, #SOUND_SCRAPE_SOUNDS)], 50, math_random(92, 106))
	end

	local mass = math_max(phys:GetMass(), 1)
	local stiffness = math_Clamp(14 - (self.HeldTotalMass or mass) * 0.045, 6.5, 14)
	local targetVel = offset * stiffness + plyVel
	local targetSpd = targetVel:Length()
	if targetSpd > 260 then
		targetVel:Mul(260 / targetSpd)
	end

	local velErr = targetVel - phys:GetVelocity()
	local damping = 1 - math_exp(-18 * tickDt)
	local dv = velErr * damping
	local maxDv = 1800 * tickDt
	local dvLen = dv:Length()
	if dvLen > maxDv then
		dv:Mul(maxDv / dvLen)
	end

	phys:ApplyForceOffset(dv * mass, anchorWorld)

	if phys:IsGravityEnabled() then
		phys:ApplyForceCenter(-physenv.GetGravity() * (mass * tickDt))
	end

	local angDamp = 1 - math_exp(-10 * tickDt)
	phys:AddAngleVelocity(phys:GetAngleVelocity() * -angDamp)
end

local function isInAnyVehicle(ply)
	local internal = IC2 and IC2._I
	if internal and internal.IsPlayerInExternalVehicle then
		return internal.IsPlayerInExternalVehicle(ply)
	end
	return ply:InVehicle() or (isfunction(ply.GetDrivingEntity) and IsValid(ply:GetDrivingEntity()))
end

function SWEP:ExecutePunch(isRightArm)
	local ply = self:GetOwner()
	if not IsValid(ply) or isInAnyVehicle(ply) then return end

	ply:SetAnimation(PLAYER_ATTACK1)

	local isUppercut = self:GetComboStreak() >= self.ComboCount
	local attackType = isUppercut and ATTACK_UPPERCUT or (isRightArm and ATTACK_RIGHT or ATTACK_LEFT)
	local gesture = isUppercut and "fists_uppercut" or (isRightArm and "fists_right" or "fists_left")
	self:PlayVMSequence(gesture)

	local strikes = self:GetConsecutiveStrikes() + 1
	local fatiguePenalty = 0
	local swingPitch = sharedRandInt("IC2Hands_SwingPitch", 96, 104, strikes)

	if strikes >= self.FatigueStrikes then
		fatiguePenalty = self.FatiguePenalty
		strikes = 0
		swingPitch = 78
	end

	self:SetConsecutiveStrikes(strikes)
	self:SetPendingAttackType(attackType)

	if IsFirstTimePredicted() then
		self:EmitSound(self.SwingSound, 70, swingPitch)
	end

	local now = CurTime()
	self:SetMeleeTimestamp(now + self.HitDelay)

	local nextFire = now + self.SwingCooldown + fatiguePenalty
	self:SetNextPrimaryFire(nextFire)
	self:SetNextSecondaryFire(nextFire)
end

local function isDoorLockedServer(door)
	if door.isKeysLocked and door:isKeysLocked() then return true end
	return door:GetInternalVariable("m_bLocked") == true
end

local function tryKickDoorServer(ply, target)
	if not (CV_DOOR_KICK and CV_DOOR_KICK:GetBool()) then return end

	if isDoorLockedServer(target) then
		target:EmitSound(SOUND_DOOR_LOCKED, 75, sharedRandInt("IC2Hands_DoorLockPitch", 95, 105))
		target:EmitSound(SOUND_DOOR_THUD, 70, sharedRandInt("IC2Hands_DoorThudPitch", 92, 104))
		return
	end

	if hook.Run("PlayerUse", ply, target) == false then return end

	local cls = target:GetClass()
	local flags = target:GetSpawnFlags()

	if cls == "prop_door_rotating" then
		local lockedFlag = bit_band(flags, SF_DOOR_START_LOCKED) ~= 0
			and target:GetInternalVariable("m_bLocked") ~= false
		if bit_band(flags, SF_PROP_DOOR_IGNORE_USE) ~= 0 or lockedFlag then return end

		local doorState = target:GetInternalVariable("m_eDoorState")
		if doorState == nil or doorState == 0 then
			local knockIdx = sharedRandInt("IC2Hands_DoorKnockIdx", 1, #SOUND_DOOR_KNOCK)
			target:EmitSound(SOUND_DOOR_KNOCK[knockIdx], 75, sharedRandInt("IC2Hands_DoorKnockPitch", 92, 104))
			target:Fire("OpenAwayFrom", "!activator", 0, ply)
		end
	elseif cls == "func_door_rotating" then
		if bit_band(flags, SF_FUNC_DOOR_USE_OPENS) == 0 then return end

		local toggleState = target:GetInternalVariable("m_toggle_state")
		if toggleState == nil or toggleState == 1 then
			local knockIdx = sharedRandInt("IC2Hands_DoorKnockIdx", 1, #SOUND_DOOR_KNOCK)
			target:EmitSound(SOUND_DOOR_KNOCK[knockIdx], 75, sharedRandInt("IC2Hands_DoorKnockPitch", 92, 104))
			target:Fire("Open", "", 0, ply)
		end
	end
end

local function canPunchPushTarget(ply, target)
	if target:IsWorld() then return false end
	if target:IsPlayer() then
		return hook.Run("PlayerShouldTakeDamage", target, ply) ~= false
	end
	if target:IsNPC() or target:IsNextBot() then return true end
	if target.CPPICanPhysgun and not target:CPPICanPhysgun(ply) then return false end
	if target.CPPICanPickup and not target:CPPICanPickup(ply) then return false end
	if hook.Run("AllowPlayerPickup", ply, target) == false then return false end

	return true
end

function SWEP:ProcessHit()
	local ply = self:GetOwner()
	if not IsValid(ply) or ply:InVehicle() then return end

	local eyePos = ply:GetShootPos()
	local aimDir = ply:GetAimVector()
	local reachPos = eyePos + aimDir * self.HitDistance
	local isPlayer = ply:IsPlayer()

	if SERVER and isPlayer then ply:LagCompensation(true) end

	TRACE_RAY.start = eyePos
	TRACE_RAY.endpos = reachPos
	TRACE_RAY.filter = ply
	util_TraceLine(TRACE_RAY)
	TRACE_RAY.filter = nil
	local trace = TRACE_RAY_OUT

	if not IsValid(trace.Entity) then
		TRACE_BOX.start = eyePos
		TRACE_BOX.endpos = reachPos
		TRACE_BOX.filter = ply
		util_TraceHull(TRACE_BOX)
		TRACE_BOX.filter = nil
		trace = TRACE_BOX_OUT
	end

	if SERVER and isPlayer then ply:LagCompensation(false) end

	local hit = trace.Hit
	local hitSky = trace.HitSky
	local hitPos = trace.HitPos
	local hitNormal = trace.HitNormal
	local hitMatType = trace.MatType
	local hitPhysBone = trace.PhysicsBone
	local target = trace.Entity

	local attackType = self:GetPendingAttackType()
	local scale = CV_PUSH_SCALE and CV_PUSH_SCALE:GetFloat() or 1

	if hit and IsFirstTimePredicted() and not (game.SinglePlayer() and CLIENT) then
		self:EmitSound(self.HitSound, 75, sharedRandInt("IC2Hands_HitPitch", 94, 106, attackType))
	end

	if not SERVER then return end

	if hit and not hitSky and FLESH_MATERIALS[hitMatType] then
		util.Decal("Blood", hitPos + hitNormal, hitPos - hitNormal, ply)
	end

	if IsValid(target) and ROTATING_DOOR_CLASSES[target:GetClass()] then
		tryKickDoorServer(ply, target)
	end

	local landed = false
	if IsValid(target) then
		local allowCombat = not CV_ALLOW_COMBAT or CV_ALLOW_COMBAT:GetBool()
		local isLiving = target:IsNPC() or target:IsPlayer() or target:IsNextBot()
		local damageable = isLiving or target:Health() > 0
		local canDmg = allowCombat and damageable
			and (not target:IsPlayer() or hook.Run("PlayerShouldTakeDamage", target, ply) ~= false)

		if canDmg and IsValid(target) then
			local info = DamageInfo()
			info:SetAttacker(ply)
			info:SetInflictor(self)
			info:SetWeapon(self)
			info:SetDamageType(DMG_CLUB)
			info:SetDamagePosition(hitPos)

			local rightVec = ply:GetRight()
			local fwdVec = ply:GetForward()
			local dmgSpec = self.HitDamage

			if attackType == ATTACK_UPPERCUT then
				info:SetDamageForce(ply:GetUp() * (5158 * scale) + fwdVec * (10012 * scale))
				dmgSpec = self.ComboDamage
			elseif attackType == ATTACK_RIGHT then
				info:SetDamageForce(rightVec * (-4912 * scale) + fwdVec * (9989 * scale))
			else
				info:SetDamageForce(rightVec * (4912 * scale) + fwdVec * (9998 * scale))
			end

			local dmgVal = istable(dmgSpec)
				and sharedRandInt("IC2Hands_PunchDmg", dmgSpec[1], dmgSpec[2], attackType)
				or dmgSpec
			info:SetDamage(dmgVal)

			if isPlayer then SuppressHostEvents(NULL) end
			local ok, err = pcall(target.TakeDamageInfo, target, info)
			if isPlayer then SuppressHostEvents(IsValid(ply) and ply or NULL) end
			if not ok then
				ErrorNoHalt("IC2Hands: TakeDamageInfo failed: ", err, "\n")
			end

			landed = ok
		end

		if allowCombat and not landed and IsValid(target) and canPunchPushTarget(ply, target) then
			local phys = target:GetPhysicsObjectNum(hitPhysBone or 0)
			if not IsValid(phys) then phys = target:GetPhysicsObject() end
			if IsValid(phys) and phys:IsMoveable() then
				local effMass = math_min(phys:GetMass(), self.MaxImpulseMass)
				phys:ApplyForceOffset(aimDir * (self.HitForceScale * effMass * scale), hitPos)
			end
		end
	end

	if not IsValid(self) then return end

	if landed and attackType ~= ATTACK_UPPERCUT then
		self:SetComboStreak(self:GetComboStreak() + 1)
	else
		self:SetComboStreak(0)
	end
end

local function applySafeShove(ply, ent, aimDir)
	local aimFlat = Vector(aimDir.x, aimDir.y, 0)
	if aimFlat:LengthSqr() <= 0.001 then return end
	aimFlat:Normalize()

	local curVel = ent:GetVelocity()
	local proj = curVel.x * aimFlat.x + curVel.y * aimFlat.y
	local addSpd = math_Clamp(MAX_SHOVE_SPEED - proj, 0, 165)
	ent:SetVelocity(Vector(aimFlat.x * addSpd, aimFlat.y * addSpd, ent:OnGround() and 45 or 0))

	if not ply:IsFrozen() then
		ply:SetVelocity(-aimFlat * 35)
	end

	local sndIdx = sharedRandInt("IC2Hands_ShoveIdx", 1, #SOUND_HEAVY_LIFT)
	ply:EmitSound(SOUND_HEAVY_LIFT[sndIdx], 60, sharedRandInt("IC2Hands_ShovePitch", 95, 108))
end

local function canShovePlayer(ply, ent, maxReach)
	if not ply:KeyDown(IN_SPEED) then return false end
	if not (CV_ALLOW_PUSH and CV_ALLOW_PUSH:GetBool()) then return false end
	if ply:GetObserverMode() ~= OBS_MODE_NONE or ply:IsFrozen() or isInAnyVehicle(ply) then return false end
	if ply.isArrested and ply:isArrested() then return false end
	if not ent:Alive() or isInAnyVehicle(ent) or ent:GetMoveType() ~= MOVETYPE_WALK then return false end
	if ent:GetObserverMode() ~= OBS_MODE_NONE or ent:IsFlagSet(FL_NOTARGET) then return false end
	if ent:IsFrozen() or ent:HasGodMode() then return false end
	if not SERVER then return true end
	if hook.Run("PlayerShouldTakeDamage", ent, ply) == false then return false end
	if not IsValid(ent) or not IsValid(ply) then return false end
	if not ent:Alive() or isInAnyVehicle(ent) or ent:GetMoveType() ~= MOVETYPE_WALK then return false end
	if ent:GetObserverMode() ~= OBS_MODE_NONE or ent:IsFlagSet(FL_NOTARGET) then return false end
	if ent:IsFrozen() or ent:HasGodMode() then return false end
	local reachLimit = maxReach + 24
	if ent:WorldSpaceCenter():DistToSqr(ply:GetShootPos()) > reachLimit * reachLimit then
		return false
	end

	return true
end

function SWEP:PrimaryAttack()
	if self:GetCombatState() then
		if not IsFirstTimePredicted() then return end
		self:ExecutePunch(false)
		return
	end

	if IsValid(self:GetCarriedEntity()) or self:GetWaitAttackRelease() then return end
	if not IsFirstTimePredicted() then return end

	local ply = self:GetOwner()
	if not IsValid(ply) then return end

	local eyePos = ply:GetShootPos()
	local aimDir = ply:GetAimVector()

	local isPlayer = ply:IsPlayer()
	if SERVER and isPlayer then ply:LagCompensation(true) end
	TRACE_RAY.start = eyePos
	TRACE_RAY.endpos = eyePos + aimDir * self.ReachDistance
	TRACE_RAY.filter = ply
	util_TraceLine(TRACE_RAY)
	TRACE_RAY.filter = nil
	if SERVER and isPlayer then ply:LagCompensation(false) end

	local ent = TRACE_RAY_OUT.Entity
	local hitPos = TRACE_RAY_OUT.HitPos
	local hitPhysBone = TRACE_RAY_OUT.PhysicsBone

	if IsValid(ent) and ent:IsPlayer() and not isInAnyVehicle(ply)
		and canShovePlayer(ply, ent, self.ReachDistance) then
		if SERVER and IsValid(ent) and IsValid(ply) then
			applySafeShove(ply, ent, aimDir)
		end
		self:SetWaitAttackRelease(true)
		self:SetNextPrimaryFire(CurTime() + 0.65)
		self:SyncHoldType()
		return
	end

	local grabbed = false
	if SERVER and IsValid(ent) and not isInAnyVehicle(ply) and self:IsEligibleForPickup(ent, hitPhysBone) then
		grabbed = self:GrabObject(ent, hitPhysBone, hitPos, eyePos:Distance(hitPos), true)
	end

	if grabbed then
		self:SetNextPrimaryFire(CurTime() + 0.2)
	else
		self:SetWaitAttackRelease(true)
		self:SetNextPrimaryFire(CurTime() + 0.1)
	end

	self:SyncHoldType()
end

function SWEP:SecondaryAttack()
	if self:GetCombatState() then
		if not IsFirstTimePredicted() then return end
		self:ExecutePunch(true)
		return
	end

	if not IsFirstTimePredicted() then return end

	local ply = self:GetOwner()
	if not IsValid(ply) or isInAnyVehicle(ply) then return end

	local now = CurTime()
	if IsValid(self:GetCarriedEntity()) then
		if SERVER and (now - (self.HeldStartTime or 0)) > 0.18 then
			self:SetWaitAttackRelease(true)
			self:ReleaseObject(true)
		end
		self:SetNextSecondaryFire(now + 0.35)
		return
	end

	local eyePos = ply:GetShootPos()
	TRACE_RAY.start = eyePos
	TRACE_RAY.endpos = eyePos + ply:GetAimVector() * self.ReachDistance
	TRACE_RAY.filter = ply
	util_TraceLine(TRACE_RAY)
	TRACE_RAY.filter = nil

	local ent = TRACE_RAY_OUT.Entity
	if not IsValid(ent) then return end

	local cls = ent:GetClass()
	if ROTATING_DOOR_CLASSES[cls] or cls == "func_door" then
		if not ply:Alive() or ply:IsFrozen() or ply:GetObserverMode() ~= OBS_MODE_NONE then return end
		if ply.isArrested and ply:isArrested() then return end
		if SERVER then
			if hook.Run("IC2Hands_CanKnockDoor", ply, ent) == false then return end
			local knockIdx = sharedRandInt("IC2Hands_KnockIdx", 1, #SOUND_DOOR_KNOCK)
			ent:EmitSound(SOUND_DOOR_KNOCK[knockIdx], 80, sharedRandInt("IC2Hands_KnockPitch", 90, 110))
			ply:DoCustomAnimEvent(PLAYERANIMEVENT_CUSTOM_GESTURE, ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST)
		end
		self:SetNextSecondaryFire(now + 0.35)
	end
end

function SWEP:Think()
	local ply = self:GetOwner()
	if not IsValid(ply) then return end

	local now = CurTime()
	if self:GetCombatState() then
		local idleTime = self:GetIdleTimestamp()
		if idleTime > 0 and now > idleTime then
			self:PlayVMSequence("fists_idle_0" .. sharedRandInt("IC2Hands_Idle", 1, 2, self:EntIndex()))
		end

		local meleeTime = self:GetMeleeTimestamp()
		if meleeTime > 0 and now > meleeTime and (SERVER or IsFirstTimePredicted()) then
			self:SetMeleeTimestamp(0)
			if ply:Alive() and not isInAnyVehicle(ply) then
				self:ProcessHit()
			end
		end

		local nextFire = self:GetNextPrimaryFire()
		if self:GetComboStreak() > 0 and now > nextFire + self.ComboResetTime then
			self:SetComboStreak(0)
		end
		if self:GetConsecutiveStrikes() > 0 and now > nextFire + 1.35 then
			self:SetConsecutiveStrikes(0)
		end
		return
	end

	local attackDown = ply:KeyDown(IN_ATTACK)
	if not attackDown and self:GetWaitAttackRelease() then
		self:SetWaitAttackRelease(false)
	end
	if self._lastAttackState ~= attackDown then
		self._lastAttackState = attackDown
		self:SyncHoldType()
	end
end

if CLIENT then
	local function shouldHidePassiveHands(wep)
		if not IsValid(wep) or not wep.IsIC2Hands or wep:GetCombatState() then
			return false
		end
		local internal = IC2 and IC2._I
		if internal and internal.IsVManipActive and internal.IsVManipActive() then
			return false
		end
		if IC2 and IC2.IsActive and IC2.IsActive() and internal and internal.S and internal.S.drawBody then
			return true
		end

		return false
	end

	function SWEP:PreDrawViewModel(vm)
		local ply = self:GetOwner()
		if IsValid(ply) and vm and vm ~= ply:GetViewModel() then
			return false
		end
		if shouldHidePassiveHands(self) then
			return true
		end
		if IC2 and IC2.IsViewModelHidden and IC2.IsViewModelHidden() then
			return true
		end

		return false
	end

	function SWEP:CalcViewModelView(_, _, _, pos, ang)
		if not self:GetCombatState() then return pos, ang end
		if IC2 and IC2.IsViewModelHidden and IC2.IsViewModelHidden() then return pos, ang end

		local ply = self:GetOwner()
		if not IsValid(ply) then return pos, ang end

		local shootPos = ply:GetShootPos()
		TRACE_RAY.start = shootPos
		TRACE_RAY.endpos = shootPos + ply:GetAimVector() * 30
		TRACE_RAY.filter = ply
		util_TraceLine(TRACE_RAY)
		TRACE_RAY.filter = nil

		local targetTuck = TRACE_RAY_OUT.Hit and (1 - TRACE_RAY_OUT.Fraction) or 0
		local dt = math_Clamp(FrameTime(), 0.001, 0.05)
		self.WallTuck = Lerp(1 - math_exp(-12 * dt), self.WallTuck or 0, targetTuck)

		if self.WallTuck > 0.005 then
			pos = pos - ang:Forward() * (self.WallTuck * 9) - ang:Up() * (self.WallTuck * 3.5)
		end

		return pos, ang
	end

	-- Empty override prevents default worldmodel error rendering for bare hands
	function SWEP:DrawWorldModel()
	end

	hook.Add("PreDrawPlayerHands", "IC2Hands_HidePassiveHands", function(_, _, _, wep)
		if shouldHidePassiveHands(wep) then
			return true
		end
	end)
end

hook.Add("SetupMove", "IC2Hands_CarrySpeed", function(ply, mv)
	local wep = ply:GetActiveWeapon()
	if not IsValid(wep) or not wep.IsIC2Hands then return end
	if not IsValid(wep:GetCarriedEntity()) then return end

	local mass = wep:GetCarriedMass()
	local maxMass = getMaxCarryMass()
	local ratio = math_Clamp(mass / maxMass, 0, 1.2)
	local mult = math_Clamp(1 - ratio * 0.52, 0.45, 0.92)

	mv:SetMaxSpeed(mv:GetMaxSpeed() * mult)
	mv:SetMaxClientSpeed(mv:GetMaxClientSpeed() * mult)
end)

if SERVER then
	hook.Add("Tick", "IC2Hands_CarryPhysicsTick", function()
		for wep in pairs(activeCarry) do
			if not IsValid(wep) then
				activeCarry[wep] = nil
			else
				local ply = wep:GetOwner()
				local invalid = not IsValid(ply)
					or not ply:Alive()
					or isInAnyVehicle(ply)
					or ply:GetMoveType() == MOVETYPE_NOCLIP
					or ply:IsFrozen()
					or ply:GetObserverMode() ~= OBS_MODE_NONE
					or (ply.isArrested and ply:isArrested())
					or ply:GetActiveWeapon() ~= wep
					or not IsValid(wep.HeldEntity)
					or not ply:KeyDown(IN_ATTACK)

				if invalid then
					wep:ReleaseObject(false)
				else
					wep:MaintainObjectPhysics()
				end
			end
		end
	end)

	local function releasePlayerHands(ply)
		if not IsValid(ply) then return end

		local active = ply:GetActiveWeapon()
		if IsValid(active) and active.IsIC2Hands and active.ReleaseObject then
			active:SetMeleeTimestamp(0)
			active:ReleaseObject(false)
		end

		for wep in pairs(activeCarry) do
			if not IsValid(wep) then
				activeCarry[wep] = nil
			elseif wep:GetOwner() == ply then
				wep:ReleaseObject(false)
			end
		end
	end

	hook.Add("PlayerDeath", "IC2Hands_DeathCleanup", releasePlayerHands)
	hook.Add("PlayerSilentDeath", "IC2Hands_SilentDeathCleanup", releasePlayerHands)
	hook.Add("PlayerDisconnected", "IC2Hands_DisconnectCleanup", releasePlayerHands)
	hook.Add("PlayerEnteredVehicle", "IC2Hands_VehicleCleanup", function(ply)
		releasePlayerHands(ply)
	end)

	local function guardHeldEntity(ply, ent)
		if not IsValid(ent) then return end
		local holder = ent._IC2_HeldBy
		if not IsValid(holder) then return end

		local holderPly = holder:GetOwner()
		if not IsValid(holderPly) or holderPly ~= ply then
			return false
		end
	end

	hook.Add("PhysgunPickup", "IC2Hands_PhysgunPickupGuard", guardHeldEntity)
	hook.Add("GravGunPickupAllowed", "IC2Hands_GravGunPickupGuard", guardHeldEntity)
	hook.Add("GravGunPunt", "IC2Hands_GravGunPuntGuard", guardHeldEntity)
	hook.Add("AllowPlayerPickup", "IC2Hands_UsePickupGuard", function(_, ent)
		if IsValid(ent) and IsValid(ent._IC2_HeldBy) then
			return false
		end
	end)

	hook.Add("PlayerLoadout", "IC2Hands_PlayerLoadout", function(ply)
		local mode = CV_LOADOUT and CV_LOADOUT:GetInt() or 1
		if mode <= 0 then return end
		if mode == 1 and engine.ActiveGamemode() ~= "sandbox" then return end
		if not IsValid(ply) then return end

		timer.Simple(0, function()
			if not IsValid(ply) or not ply:Alive() then return end
			if ply:Team() == TEAM_SPECTATOR or ply:GetObserverMode() ~= OBS_MODE_NONE or ply:IsFrozen() then return end
			if ply.isArrested and ply:isArrested() then return end
			if not ply:HasWeapon(SWEP_CLASS) then
				ply:Give(SWEP_CLASS)
			end
		end)
	end)
end
