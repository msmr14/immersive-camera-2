AddCSLuaFile()

--------------------------------------------------------------------------------
-- ConVars & Configuration
--------------------------------------------------------------------------------

local SV_CVAR_FLAGS = SERVER and {FCVAR_REPLICATED, FCVAR_ARCHIVE, FCVAR_NOTIFY} or {FCVAR_REPLICATED}

local function ResolveSharedConVar(key, name, defaultVal, helpText, minVal, maxVal)
	local internal = IC2 and IC2._I
	if istable(internal) then
		local entry = istable(internal.SV_CVARS) and internal.SV_CVARS[key]
			or (istable(internal.SV_CVAR_BY_NAME) and internal.SV_CVAR_BY_NAME[name])
		if entry then
			local cv = istable(entry) and entry.cvar or entry
			if cv and cv.GetFloat then
				return cv
			end
		end
	end

	local existing = GetConVar(name)
	if existing then
		return existing
	end

	return CreateConVar(name, defaultVal, SV_CVAR_FLAGS, helpText, minVal, maxVal)
end

local CV_MAX_MASS = ResolveSharedConVar(
	"hands_max_mass",
	"sv_ic2_hands_max_mass",
	"150",
	"Maximum prop mass (kg) players can carry with IC2 Hands",
	10,
	500
)
local CV_LOADOUT = ResolveSharedConVar(
	"hands_loadout",
	"sv_ic2_hands_loadout",
	"1",
	"Auto-give IC2 Hands on spawn (0 = Off, 1 = Sandbox only, 2 = All gamemodes)",
	0,
	2
)
local CV_ALLOW_PUSH = ResolveSharedConVar(
	"hands_allow_push",
	"sv_ic2_hands_allow_push",
	"1",
	"Allow shoving players with Shift + Primary Attack using IC2 Hands"
)
local CV_DOOR_KICK = ResolveSharedConVar(
	"hands_door_kick",
	"sv_ic2_hands_door_kick",
	"1",
	"Allow kicking closed doors open with IC2 Hands"
)
local CV_PUSH_SCALE = GetConVar("phys_pushscale")

--------------------------------------------------------------------------------
-- Localized Engine Functions & Constants
--------------------------------------------------------------------------------

local CurTime = CurTime
local FrameTime = FrameTime
local Lerp = Lerp
local IsValid = IsValid
local Vector = Vector
local DamageInfo = DamageInfo
local SuppressHostEvents = SuppressHostEvents
local IsFirstTimePredicted = IsFirstTimePredicted
local istable = istable
local pairs = pairs

local bit_band = bit.band
local math_random = math.random
local math_floor = math.floor
local math_max = math.max
local math_min = math.min
local math_sin = math.sin
local math_cos = math.cos
local math_exp = math.exp
local math_Clamp = math.Clamp

local util_TraceLine = util.TraceLine
local util_TraceHull = util.TraceHull
local util_SharedRandom = util.SharedRandom
local engine_TickInterval = engine.TickInterval

local SWEP_CLASS = ((SWEP and SWEP.Folder and string.match(SWEP.Folder, "([^/\\]+)$")) or "ic2_hands"):gsub("%.lua$", "")

local ATTACK_LEFT = 0
local ATTACK_RIGHT = 1
local ATTACK_UPPERCUT = 2

local MAX_RELEASE_SPEED = 240
local MAX_TOSS_SPEED = 280
local TOSS_SAFE_SPEED_SQR = 180 * 180
local TOSS_MIN_DURATION = 0.25
local COL_EXPAND_MARGIN = 4
local COL_RESTORE_INTERVAL = 0.1
local COL_RESTORE_MAX_ATTEMPTS = 50

local SF_FUNC_DOOR_USE_OPENS = 256
local SF_DOOR_START_LOCKED = 2048
local SF_PROP_DOOR_IGNORE_USE = 32768

local BOUNDS_MIN = Vector(-10, -10, -8)
local BOUNDS_MAX = Vector(10, 10, 8)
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

-- 100% Verified Base HL2 / GMod One-Shot Sounds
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

local ACTIVE_CARRY = SERVER and {} or nil

local function SharedRandInt(key, minVal, maxVal, seed)
	return math_Clamp(math_floor(util_SharedRandom(key, minVal, maxVal + 1, seed or 0)), minVal, maxVal)
end

--------------------------------------------------------------------------------
-- SWEP Metadata & Configurable Properties
--------------------------------------------------------------------------------

SWEP.PrintName = "Hands"
SWEP.Author = "Immersive Camera 2"
SWEP.Instructions = "LMB: Drag / Point (Handshake) / Left Punch | Shift+LMB: Shove | RMB: Knock / Toss / Right Punch | R: Combat Mode"
SWEP.Category = "Other"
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

-- Interop flags for Immersive Camera 2 & RP frameworks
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

--------------------------------------------------------------------------------
-- DataTables (100% Networked & Predicted State)
--------------------------------------------------------------------------------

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

--------------------------------------------------------------------------------
-- Lifecycle
--------------------------------------------------------------------------------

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
		if IsValid(vm) then
			vm:SetPlaybackRate(1)
			if self:GetCombatState() then
				local seq = vm:LookupSequence("fists_draw")
				if seq and seq >= 0 then
					vm:SendViewModelMatchingSequence(seq)
					self:QueueNextIdle()
				end
			end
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
		ACTIVE_CARRY[self] = nil
	end
end

function SWEP:OwnerChanged()
	if SERVER then
		self:ReleaseObject(false)
	end
end

--------------------------------------------------------------------------------
-- HoldType Animations (Original + DBG RP Style)
--   Idle passive       -> "normal"
--   Hold LMB (air/RP)  -> "pistol" (reach out hand / handshake / point)
--   Drag prop/ragdoll  -> "magic"  ("pistol" if inside vehicle)
--   Combat stance (R)  -> "fist"
--------------------------------------------------------------------------------

function SWEP:SetGripSafe(grip)
	if self:GetHoldType() ~= grip then
		self:SetHoldType(grip)
	end
end

function SWEP:SyncHoldType()
	local ply = self:GetOwner()

	if self:GetCombatState() then
		self:SetGripSafe("fist")
		return
	end

	if IsValid(self:GetCarriedEntity()) then
		if IsValid(ply) and ply:InVehicle() then
			self:SetGripSafe("pistol")
		else
			self:SetGripSafe("magic")
		end
		return
	end

	if IsValid(ply) and ply:KeyDown(IN_ATTACK) then
		self:SetGripSafe("pistol")
		return
	end

	self:SetGripSafe("normal")
end

function SWEP:QueueNextIdle()
	local ply = self:GetOwner()
	if not IsValid(ply) then return end
	local vm = ply:GetViewModel()
	if not IsValid(vm) then return end

	local rate = vm:GetPlaybackRate()
	if rate <= 0 then rate = 1 end
	self:SetIdleTimestamp(CurTime() + vm:SequenceDuration() / rate)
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
		local ply = self:GetOwner()
		if IsValid(ply) then
			local vm = ply:GetViewModel()
			if IsValid(vm) then
				local seq = vm:LookupSequence("fists_draw")
				if seq and seq >= 0 then
					vm:SendViewModelMatchingSequence(seq)
					self:QueueNextIdle()
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Safe Collision Restoration (Zero Prop-Kill, Zero Stuck Players)
--------------------------------------------------------------------------------

if SERVER then
	local function IsAnyPlayerIntersecting(ent)
		local entMins, entMaxs = ent:WorldSpaceAABB()
		local eMinX = entMins.x - COL_EXPAND_MARGIN
		local eMinY = entMins.y - COL_EXPAND_MARGIN
		local eMinZ = entMins.z - COL_EXPAND_MARGIN
		local eMaxX = entMaxs.x + COL_EXPAND_MARGIN
		local eMaxY = entMaxs.y + COL_EXPAND_MARGIN
		local eMaxZ = entMaxs.z + COL_EXPAND_MARGIN

		for _, ply in player.Iterator() do
			if IsValid(ply) and ply:Alive() and not ply:InVehicle() then
				local plyPos = ply:GetPos()
				local pMins, pMaxs
				if ply:Crouching() then
					pMins, pMaxs = ply:GetHullDuck()
				else
					pMins, pMaxs = ply:GetHull()
				end

				local overlapX = (plyPos.x + pMaxs.x >= eMinX) and (plyPos.x + pMins.x <= eMaxX)
				local overlapY = (plyPos.y + pMaxs.y >= eMinY) and (plyPos.y + pMins.y <= eMaxY)
				local overlapZ = (plyPos.z + pMaxs.z >= eMinZ) and (plyPos.z + pMins.z <= eMaxZ)
				if overlapX and overlapY and overlapZ then
					return true
				end
			end
		end

		return false
	end

	local function IsPropMovingFast(ent)
		local phys = ent:GetPhysicsObject()
		if IsValid(phys) and phys:GetVelocity():LengthSqr() > TOSS_SAFE_SPEED_SQR then
			return true
		end

		return false
	end

	local function RestoreCollisionSafe(ent, isToss)
		if not IsValid(ent) then return end
		local saved = ent._IC2_SavedColGroup
		if saved == nil then return end
		if ent._IC2_HeldBy and IsValid(ent._IC2_HeldBy) then return end

		if not isToss and not IsAnyPlayerIntersecting(ent) then
			if ent:GetCollisionGroup() == COLLISION_GROUP_WEAPON then
				ent:SetCollisionGroup(saved)
			end
			ent._IC2_SavedColGroup = nil
			return
		end

		local timerID = "IC2Hands_ColRestore_" .. ent:EntIndex()
		local releaseTime = CurTime()
		local attempts = 0

		-- Delay restore while a player intersects or a tossed prop is fast, up to the attempt cap
		timer.Create(timerID, COL_RESTORE_INTERVAL, 0, function()
			if not IsValid(ent) or ent._IC2_SavedColGroup == nil or (ent._IC2_HeldBy and IsValid(ent._IC2_HeldBy)) then
				timer.Remove(timerID)
				return
			end

			attempts = attempts + 1
			local exhausted = attempts >= COL_RESTORE_MAX_ATTEMPTS
			local blocked = false
			if isToss and not exhausted then
				blocked = (CurTime() - releaseTime) < TOSS_MIN_DURATION or IsPropMovingFast(ent)
			end
			if not blocked and not exhausted and IsAnyPlayerIntersecting(ent) then
				blocked = true
			end
			if blocked then return end

			if ent:GetCollisionGroup() == COLLISION_GROUP_WEAPON then
				ent:SetCollisionGroup(ent._IC2_SavedColGroup)
			end
			ent._IC2_SavedColGroup = nil
			timer.Remove(timerID)
		end)
	end

	SWEP._RestoreCollisionSafe = RestoreCollisionSafe
end

--------------------------------------------------------------------------------
-- Prop Protection, Anti-Prop-Fly & Pickup Validation
--------------------------------------------------------------------------------

local function GetRagdollTotalMass(ent)
	local total = 0
	local count = ent:GetPhysicsObjectCount()
	for i = 0, count - 1 do
		local p = ent:GetPhysicsObjectNum(i)
		if IsValid(p) then
			total = total + p:GetMass()
		end
	end

	return math_max(total, 1)
end

local function WakeAllPhysicsObjects(ent)
	local count = ent:GetPhysicsObjectCount()
	for i = 0, count - 1 do
		local p = ent:GetPhysicsObjectNum(i)
		if IsValid(p) then
			p:Wake()
		end
	end
end

function SWEP:IsStandingOnEntity(ply, ent)
	local ground = ply:GetGroundEntity()
	if ground == ent then
		return true
	end

	-- Ragdolls lie flat on the floor next to your feet; never false-positive on their AABB
	if ent:GetClass() == "prop_ragdoll" then
		return false
	end

	-- Block welded multi-prop surf/fly chains
	if SERVER and IsValid(ground) and not ground:IsWorld() and constraint.HasConstraints(ent) then
		local linked = constraint.GetAllConstrainedEntities(ent)
		if linked and linked[ground] then
			return true
		end
	end

	-- Reject grabbing solid props directly underneath the player's feet
	local entMins, entMaxs = ent:WorldSpaceAABB()
	local plyPos = ply:GetPos()
	local plyMins, plyMaxs = ply:OBBMins(), ply:OBBMaxs()

	local withinX = (plyPos.x + plyMaxs.x >= entMins.x - 4) and (plyPos.x + plyMins.x <= entMaxs.x + 4)
	local withinY = (plyPos.y + plyMaxs.y >= entMins.y - 4) and (plyPos.y + plyMins.y <= entMaxs.y + 4)
	local underFeet = (plyPos.z >= entMaxs.z - 6) and (plyPos.z <= entMaxs.z + 14)

	return withinX and withinY and underFeet
end

function SWEP:IsEligibleForPickup(ent, physBone)
	if not IsValid(ent) then return false end
	if ent:IsWorld() or ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() or ent:IsVehicle() or ent:IsWeapon() then
		return false
	end
	if ent:IsConstraint() or ent:IsFlagSet(FL_DONTTOUCH) or ent:IsPlayerHolding() then
		return false
	end
	if ent:GetMoveType() ~= MOVETYPE_VPHYSICS then
		return false
	end

	local class = ent:GetClass()
	if DO_NOT_DRAG_CLASSES[class] then
		return false
	end
	if not VALID_OBJECT_CLASSES[class] and ent.IsLoot ~= true and ent.CanPickup ~= true then
		return false
	end

	local ply = self:GetOwner()
	if not IsValid(ply) then return false end

	if self:IsStandingOnEntity(ply, ent) then
		return false
	end

	if SERVER then
		-- Prevent two players tug-of-warring the same held entity
		if ent._IC2_HeldBy and IsValid(ent._IC2_HeldBy) and ent._IC2_HeldBy ~= self then
			return false
		end

		local isRagdoll = (class == "prop_ragdoll")

		-- Full Prop Protection: CPPI + GMod hooks
		if isRagdoll then
			if ent.CPPICanPhysgun and not ent:CPPICanPhysgun(ply) then
				return false
			end
			if hook.Run("PhysgunPickup", ply, ent) == false then
				return false
			end
		else
			if ent.CPPICanPickup and not ent:CPPICanPickup(ply) then
				return false
			end
			if ent.CPPICanPhysgun and not ent:CPPICanPhysgun(ply) then
				return false
			end
			if hook.Run("AllowPlayerPickup", ply, ent) == false then
				return false
			end
			if hook.Run("PhysgunPickup", ply, ent) == false then
				return false
			end
		end

		if not IsValid(ent) or not IsValid(ply) then return false end

		local phys = ent:GetPhysicsObjectNum(physBone or 0)
		if not IsValid(phys) then
			phys = ent:GetPhysicsObject()
		end
		if not IsValid(phys) or not phys:IsMoveable() or not phys:IsMotionEnabled() then
			return false
		end

		local maxMass = math_Clamp(CV_MAX_MASS:GetFloat(), 10, 500)
		if isRagdoll then
			if GetRagdollTotalMass(ent) > (maxMass * 1.6) then
				return false
			end
		else
			local totalMass = GetRagdollTotalMass(ent)
			if SERVER and constraint.HasConstraints(ent) then
				local linkedEnts = constraint.GetAllConstrainedEntities(ent) or {}
				for linkedEnt in pairs(linkedEnts) do
					if linkedEnt ~= ent and IsValid(linkedEnt) then
						totalMass = totalMass + GetRagdollTotalMass(linkedEnt)
					end
				end
			end

			if totalMass > maxMass then
				return false
			end
		end
	end

	return true
end

--------------------------------------------------------------------------------
-- Object Grab, DBG-Style Ragdoll & Prop Carry Physics, Release & Gentle Toss
--------------------------------------------------------------------------------

function SWEP:GetCarrying()
	local ent = self:GetCarriedEntity()
	return IsValid(ent) and ent or nil
end

function SWEP:GrabObject(ent, boneIndex, impactPos, dist)
	if not SERVER then return end

	if IsValid(self.HeldEntity) then
		self:ReleaseObject(false)
	end

	local ply = self:GetOwner()
	if not IsValid(ent) or not IsValid(ply) then return end

	local phys = ent:GetPhysicsObjectNum(boneIndex or 0)
	if not IsValid(phys) then
		phys = ent:GetPhysicsObject()
	end
	if not IsValid(phys) then return end

	local isRagdoll = (ent:GetClass() == "prop_ragdoll")
	local totalMass = isRagdoll and GetRagdollTotalMass(ent) or math_max(phys:GetMass(), 1)

	self.HeldEntity = ent
	self.HeldBone = boneIndex or 0
	self.HeldPhysics = phys
	self.HeldIsRagdoll = isRagdoll
	self.HeldTotalMass = totalMass
	self.HeldDistance = isRagdoll and math_Clamp(dist or 64, 36, 86) or math_Clamp(dist or 52, 28, 82)
	self.HeldStartTime = CurTime()

	-- Bone-local anchor (tracks exact grabbed limb/collar/point on ragdolls AND props)
	self.LocalAnchor = impactPos and phys:WorldToLocal(impactPos) or Vector(0, 0, 0)

	ent._IC2_HeldBy = self
	timer.Remove("IC2Hands_ColRestore_" .. ent:EntIndex())
	ACTIVE_CARRY[self] = true

	-- Wake all bones on ragdolls so sleeping limbs don't glue the corpse to the floor
	if isRagdoll then
		WakeAllPhysicsObjects(ent)
	else
		local curCol = ent:GetCollisionGroup()
		if curCol == COLLISION_GROUP_NONE or curCol == COLLISION_GROUP_INTERACTIVE then
			ent._IC2_SavedColGroup = curCol
			ent:SetCollisionGroup(COLLISION_GROUP_WEAPON)
		end
		phys:Wake()
	end

	self:SetCarriedEntity(ent)
	self:SetCarriedMass(totalMass)
	self:SyncHoldType()

	if totalMass >= 35 then
		ply:EmitSound(SOUND_HEAVY_LIFT[math_random(1, #SOUND_HEAVY_LIFT)], 60, math_random(88, 98))
	end
end

function SWEP:ReleaseObject(tossForward)
	if not SERVER then return end

	ACTIVE_CARRY[self] = nil

	local ent = self.HeldEntity
	local phys = self.HeldPhysics
	local isRagdoll = self.HeldIsRagdoll
	local totalMass = self.HeldTotalMass or 1
	local ply = self:GetOwner()

	self.HeldEntity = nil
	self.HeldBone = nil
	self.HeldPhysics = nil
	self.HeldIsRagdoll = nil
	self.HeldTotalMass = nil
	self.HeldDistance = nil
	self.LocalAnchor = nil

	self:SetCarriedEntity(NULL)
	self:SetCarriedMass(0)

	if IsValid(ent) then
		if ent._IC2_HeldBy == self then
			ent._IC2_HeldBy = nil
		end

		local didToss = false

		if IsValid(phys) then
			-- Cap release velocity to prevent whip-fling prop-killing
			local curVel = phys:GetVelocity()
			local spd = curVel:Length()
			if spd > MAX_RELEASE_SPEED then
				curVel = curVel * (MAX_RELEASE_SPEED / spd)
				phys:SetVelocity(curVel)
			end

			if tossForward and IsValid(ply) then
				didToss = true
				local aimDir = ply:GetAimVector()
				if isRagdoll then
					local throwSpd = math_Clamp(260 - totalMass * 1.1, 110, MAX_RELEASE_SPEED)
					local targetVel = curVel + aimDir * throwSpd
					local targetSpd = targetVel:Length()
					if targetSpd > MAX_TOSS_SPEED then
						targetVel:Mul(MAX_TOSS_SPEED / targetSpd)
					end
					phys:ApplyForceCenter((targetVel - curVel) * math_max(phys:GetMass(), 1))
				else
					local mass = math_max(phys:GetMass(), 1)
					local throwSpd = math_Clamp(300 - mass * 1.4, 110, MAX_TOSS_SPEED)
					local targetVel = curVel + aimDir * throwSpd
					local targetSpd = targetVel:Length()
					if targetSpd > MAX_TOSS_SPEED then
						targetVel:Mul(MAX_TOSS_SPEED / targetSpd)
					end
					phys:SetVelocity(targetVel)
				end
			end
		end

		if self._RestoreCollisionSafe then
			self._RestoreCollisionSafe(ent, didToss)
		end
	end

	self:SyncHoldType()
end

function SWEP:SetCarrying(ent, boneIndex, impactPos, dist)
	if not self:IsEligibleForPickup(ent, boneIndex) then return end
	self:GrabObject(ent, boneIndex, impactPos, dist)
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

	if not phys:IsMoveable() or not phys:IsMotionEnabled() or self:IsStandingOnEntity(ply, ent) then
		self:SetWaitAttackRelease(true)
		self:ReleaseObject(false)
		return
	end

	local maxMass = math_Clamp(CV_MAX_MASS:GetFloat(), 10, 500)
	local tickDt = engine_TickInterval()
	local eyePos = ply:GetShootPos()
	local aimDir = ply:GetAimVector()
	local plyVel = ply:GetVelocity()

	if self.HeldIsRagdoll then
		self.HeldTotalMass = GetRagdollTotalMass(ent)
		local totalMass = self.HeldTotalMass
		if self:GetCarriedMass() ~= totalMass then self:SetCarriedMass(totalMass) end
		if totalMass > (maxMass * 1.6) then
			self:SetWaitAttackRelease(true)
			self:ReleaseObject(false)
			return
		end

		local boneCount = ent:GetPhysicsObjectCount()
		for i = 0, boneCount - 1 do
			local bonePhys = ent:GetPhysicsObjectNum(i)
			if IsValid(bonePhys) then
				bonePhys:Wake()
			end
		end

		local dest = eyePos + aimDir * self.HeldDistance
		local anchorWorld = self.LocalAnchor and phys:LocalToWorld(self.LocalAnchor) or phys:GetPos()
		local offset = dest - anchorWorld

		-- Generous 125u break radius so corpses drag smoothly up stairs and around corners
		if offset:LengthSqr() > 15625 then
			self:SetWaitAttackRelease(true)
			self:ReleaseObject(false)
			return
		end

		-- DBG-style total-body-scaled spring impulse on the grabbed limb (tickrate-independent)
		local effTotal = math_Clamp(totalMass, 4, 140)
		local boneMass = math_max(phys:GetMass(), 1)
		local phVel = phys:GetVelocity()

		local impulse = offset * (effTotal * 36 * tickDt)

		-- Anti-sag upward boost when lifting a heavy corpse off the ground
		if impulse.z > 0 and phVel.z < 0 then
			impulse.z = impulse.z * 1.75
		end

		local maxImp = effTotal * 2200 * tickDt
		local impLen = impulse:Length()
		if impLen > maxImp then
			impulse:Mul(maxImp / impLen)
		end

		phys:ApplyForceOffset(impulse, anchorWorld)

		-- Damping strictly bounded by boneMass so thin 2-4kg wrists/ankles never oscillate
		local linDamp = math_min(boneMass * 0.65, effTotal * 4.5 * tickDt)
		phys:ApplyForceCenter(-(phVel - plyVel * 0.65) * linDamp)

		local angDamp = math_Clamp(tickDt * 12, 0.08, 0.45)
		phys:AddAngleVelocity(phys:GetAngleVelocity() * -angDamp)
	else
		local mass = math_max(phys:GetMass(), 1)
		if mass > maxMass then
			self:SetWaitAttackRelease(true)
			self:ReleaseObject(false)
			return
		end

		phys:Wake()

		local dest = eyePos + aimDir * self.HeldDistance

		-- Subtle physical strain tremor for heavy props
		if mass > 35 then
			local strain = math_Clamp((mass - 35) / 110, 0, 1.0)
			local now = CurTime()
			dest.x = dest.x + math_sin(now * 22) * (strain * 0.55)
			dest.y = dest.y + math_cos(now * 19) * (strain * 0.55)
			dest.z = dest.z + math_sin(now * 26) * (strain * 0.35)
		end

		local anchorWorld = self.LocalAnchor and phys:LocalToWorld(self.LocalAnchor) or phys:GetPos()
		local offset = dest - anchorWorld

		if offset:LengthSqr() > 13225 then -- 115^2
			self:SetWaitAttackRelease(true)
			self:ReleaseObject(false)
			return
		end

		-- Soft wood bump sound when dragging strained / fast
		local now = CurTime()
		if (self.NextContactSound or 0) < now and offset:LengthSqr() > 256 and phys:GetVelocity():LengthSqr() > 4900 then
			self.NextContactSound = now + 0.65
			ent:EmitSound(SOUND_SCRAPE_SOUNDS[math_random(1, #SOUND_SCRAPE_SOUNDS)], 50, math_random(92, 106))
		end

		-- Tickrate-independent damped PD controller (impulse = kg * u/s)
		local stiffness = math_Clamp(14 - (mass * 0.045), 6.5, 14)
		local targetVel = offset * stiffness + plyVel
		local maxCarrySpd = 260
		local targetSpd = targetVel:Length()
		if targetSpd > maxCarrySpd then
			targetVel:Mul(maxCarrySpd / targetSpd)
		end

		local velErr = targetVel - phys:GetVelocity()
		local damping = math_Clamp(tickDt * 18, 0.08, 0.55)
		local dv = velErr * damping
		local maxDv = 1800 * tickDt
		local dvLen = dv:Length()
		if dvLen > maxDv then
			dv:Mul(maxDv / dvLen)
		end

		local impulse = dv * mass
		phys:ApplyForceOffset(impulse, anchorWorld)

		-- Exact tickrate-independent gravity cancellation
		local grav = physenv.GetGravity()
		phys:ApplyForceCenter(-grav * (mass * tickDt))

		-- Smooth angular stabilization
		local angDamp = math_Clamp(tickDt * 10, 0.05, 0.45)
		phys:AddAngleVelocity(phys:GetAngleVelocity() * -angDamp)
	end
end

--------------------------------------------------------------------------------
-- Combat: Punch Execution, Combo, Fatigue & Hit Processing
--------------------------------------------------------------------------------

function SWEP:ExecutePunch(isRightArm)
	local ply = self:GetOwner()
	if not IsValid(ply) or ply:InVehicle() then return end

	ply:SetAnimation(PLAYER_ATTACK1)

	local isUppercut = self:GetComboStreak() >= self.ComboCount
	local attackType = isUppercut and ATTACK_UPPERCUT or (isRightArm and ATTACK_RIGHT or ATTACK_LEFT)
	local gesture = isUppercut and "fists_uppercut" or (isRightArm and "fists_right" or "fists_left")

	local vm = ply:GetViewModel()
	if IsValid(vm) then
		local seq = vm:LookupSequence(gesture)
		if seq and seq >= 0 then
			vm:SendViewModelMatchingSequence(seq)
		end
	end

	local strikes = self:GetConsecutiveStrikes() + 1
	local fatiguePenalty = 0
	local swingPitch = SharedRandInt("IC2Hands_SwingPitch", 96, 104, strikes)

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

	self:QueueNextIdle()

	local now = CurTime()
	self:SetMeleeTimestamp(now + self.HitDelay)

	local nextFire = now + self.SwingCooldown + fatiguePenalty
	self:SetNextPrimaryFire(nextFire)
	self:SetNextSecondaryFire(nextFire)
end

local function IsDoorLockedServer(door)
	if door.isKeysLocked and door:isKeysLocked() then
		return true
	end
	if door:GetInternalVariable("m_bLocked") == true then
		return true
	end

	return false
end

local function TryKickDoorServer(ply, target)
	if IsDoorLockedServer(target) then
		target:EmitSound(SOUND_DOOR_LOCKED, 75, SharedRandInt("IC2Hands_DoorLockPitch", 95, 105))
		target:EmitSound(SOUND_DOOR_THUD, 70, SharedRandInt("IC2Hands_DoorThudPitch", 92, 104))
		return
	end

	if not CV_DOOR_KICK:GetBool() then return end
	if hook.Run("PlayerUse", ply, target) == false then return end

	local cls = target:GetClass()
	local flags = target:GetSpawnFlags()

	if cls == "prop_door_rotating" then
		local blockedByFlag = bit_band(flags, SF_PROP_DOOR_IGNORE_USE) ~= 0
			or (bit_band(flags, SF_DOOR_START_LOCKED) ~= 0 and target:GetInternalVariable("m_bLocked") ~= false)
		if blockedByFlag then return end

		local knockIdx = SharedRandInt("IC2Hands_DoorKnockIdx", 1, #SOUND_DOOR_KNOCK)
		target:EmitSound(SOUND_DOOR_KNOCK[knockIdx], 75, SharedRandInt("IC2Hands_DoorKnockPitch", 92, 104))

		local doorState = target:GetInternalVariable("m_eDoorState")
		if doorState == nil or doorState == 0 then
			target:Fire("OpenAwayFrom", "!activator", 0, ply)
		end
	elseif cls == "func_door_rotating" then
		if bit_band(flags, SF_FUNC_DOOR_USE_OPENS) == 0 then return end

		local knockIdx = SharedRandInt("IC2Hands_DoorKnockIdx", 1, #SOUND_DOOR_KNOCK)
		target:EmitSound(SOUND_DOOR_KNOCK[knockIdx], 75, SharedRandInt("IC2Hands_DoorKnockPitch", 92, 104))

		local toggleState = target:GetInternalVariable("m_toggle_state")
		if toggleState == nil or toggleState == 1 then
			target:Fire("Open", "", 0, ply)
		end
	end
end

local function CanPunchPushTarget(ply, target)
	if target:IsWorld() then return false end
	if target:IsPlayer() or target:IsNPC() or target:IsNextBot() then
		return true
	end
	if target.CPPICanPhysgun and not target:CPPICanPhysgun(ply) then
		return false
	end
	if hook.Run("PhysgunPickup", ply, target) == false then
		return false
	end

	return true
end

function SWEP:ProcessHit()
	local ply = self:GetOwner()
	if not IsValid(ply) then return end

	local eyePos = ply:GetShootPos()
	local aimDir = ply:GetAimVector()
	local reachPos = eyePos + aimDir * self.HitDistance
	local isPlayer = ply:IsPlayer()

	-- LagCompensation strictly scoped around the hit traces only
	if isPlayer then
		ply:LagCompensation(true)
	end

	TRACE_RAY.start = eyePos
	TRACE_RAY.endpos = reachPos
	TRACE_RAY.filter = ply
	util_TraceLine(TRACE_RAY)
	local trace = TRACE_RAY_OUT

	if not IsValid(trace.Entity) then
		TRACE_BOX.start = eyePos
		TRACE_BOX.endpos = reachPos
		TRACE_BOX.filter = ply
		util_TraceHull(TRACE_BOX)
		trace = TRACE_BOX_OUT
	end

	if isPlayer then
		ply:LagCompensation(false)
	end

	-- Snapshot trace fields before any hooks/damage callbacks can reuse trace buffers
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
		local hitPitch = SharedRandInt("IC2Hands_HitPitch", 94, 106, attackType)
		self:EmitSound(self.HitSound, 75, hitPitch)
	end

	local landed = false

	if SERVER then
		-- Only paint blood decals on flesh; fists never punch bullet holes into metal/concrete
		if hit and not hitSky and FLESH_MATERIALS[hitMatType] then
			util.Decal("Blood", hitPos + hitNormal, hitPos - hitNormal, ply)
		end

		if IsValid(target) and ROTATING_DOOR_CLASSES[target:GetClass()] then
			TryKickDoorServer(ply, target)
		end

		-- Entity damage
		if IsValid(target) and (target:IsNPC() or target:IsPlayer() or target:IsNextBot() or target:Health() > 0)
			and CanPunchPushTarget(ply, target) then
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
				and SharedRandInt("IC2Hands_PunchDmg", dmgSpec[1], dmgSpec[2], attackType)
				or dmgSpec
			info:SetDamage(dmgVal)

			SuppressHostEvents(NULL)
			target:TakeDamageInfo(info)
			SuppressHostEvents(ply)

			landed = true
		end

		-- Physics push (CPPI & PhysgunPickup guarded; capped effective mass)
		if IsValid(target) and CanPunchPushTarget(ply, target) then
			local phys = target:GetPhysicsObjectNum(hitPhysBone or 0)
			if not IsValid(phys) then
				phys = target:GetPhysicsObject()
			end
			if IsValid(phys) and phys:IsMoveable() then
				local effMass = math_min(phys:GetMass(), self.MaxImpulseMass)
				phys:ApplyForceOffset(aimDir * (self.HitForceScale * effMass * scale), hitPos)
			end
		end

		if landed and attackType ~= ATTACK_UPPERCUT then
			self:SetComboStreak(self:GetComboStreak() + 1)
		else
			self:SetComboStreak(0)
		end
	end
end

--------------------------------------------------------------------------------
-- Primary & Secondary Attacks
--------------------------------------------------------------------------------

function SWEP:PrimaryAttack()
	if self:GetCombatState() then
		if not IsFirstTimePredicted() then return end
		self:ExecutePunch(false)
		return
	end

	-- Never re-grab while already carrying or waiting for LMB release after pointing/drop/toss
	if IsValid(self:GetCarriedEntity()) or self:GetWaitAttackRelease() then return end
	if not IsFirstTimePredicted() then return end

	local ply = self:GetOwner()
	if not IsValid(ply) then return end

	local eyePos = ply:GetShootPos()
	local aimDir = ply:GetAimVector()

	TRACE_RAY.start = eyePos
	TRACE_RAY.endpos = eyePos + aimDir * self.ReachDistance
	TRACE_RAY.filter = ply
	util_TraceLine(TRACE_RAY)

	local ent = TRACE_RAY_OUT.Entity
	local hitPos = TRACE_RAY_OUT.HitPos
	local hitPhysBone = TRACE_RAY_OUT.PhysicsBone
	local grabbed = false

	if SERVER and IsValid(ent) and not ply:InVehicle() then
		if ent:IsPlayer() then
			-- Shift + LMB shoves (anti-grief guarded); plain LMB extends hand ("pistol") for RP handshake
			local canShove = ply:KeyDown(IN_SPEED)
				and CV_ALLOW_PUSH:GetBool()
				and ent:Alive()
				and not ent:InVehicle()
				and ent:GetMoveType() == MOVETYPE_WALK
				and not ent:IsFrozen()
				and not ent:HasGodMode()
				and hook.Run("PlayerShouldTakeDamage", ent, ply) ~= false

			if canShove then
				if not IsValid(ent) or not IsValid(ply) then return end
				local aimFlat = Vector(aimDir.x, aimDir.y, 0)
				if aimFlat:LengthSqr() > 0.001 then
					aimFlat:Normalize()
					ent:SetVelocity(aimFlat * 165 + Vector(0, 0, ent:OnGround() and 45 or 0))
					ply:SetVelocity(-aimFlat * 35)
					local sndIdx = SharedRandInt("IC2Hands_ShoveIdx", 1, #SOUND_HEAVY_LIFT)
					ply:EmitSound(SOUND_HEAVY_LIFT[sndIdx], 60, SharedRandInt("IC2Hands_ShovePitch", 95, 108))
				end
				self:SetWaitAttackRelease(true)
				self:SetNextPrimaryFire(CurTime() + 0.65)
				self:SyncHoldType()
				return
			end
		elseif self:IsEligibleForPickup(ent, hitPhysBone) then
			local dist = eyePos:Distance(hitPos)
			self:GrabObject(ent, hitPhysBone, hitPos, dist)
			self:SetNextPrimaryFire(CurTime() + 0.2)
			grabbed = true
		end
	end

	-- Nothing grabbed -> hold arm out ("pistol" holdtype) for RP handshake / pointing
	if not grabbed then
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
	if not IsValid(ply) or ply:InVehicle() then return end

	local now = CurTime()

	-- Gentle throw/release if currently carrying an object or ragdoll
	if IsValid(self:GetCarriedEntity()) then
		if SERVER and (now - (self.HeldStartTime or 0)) > 0.18 then
			self:SetWaitAttackRelease(true)
			self:ReleaseObject(true)
		end
		self:SetNextSecondaryFire(now + 0.35)
		return
	end

	-- Knock on doors with 3D fist-knock gesture (DBG style)
	local eyePos = ply:GetShootPos()
	TRACE_RAY.start = eyePos
	TRACE_RAY.endpos = eyePos + ply:GetAimVector() * self.ReachDistance
	TRACE_RAY.filter = ply
	util_TraceLine(TRACE_RAY)

	local ent = TRACE_RAY_OUT.Entity
	if not IsValid(ent) then return end

	local cls = ent:GetClass()
	if ROTATING_DOOR_CLASSES[cls] or cls == "func_door" then
		if SERVER then
			local knockIdx = SharedRandInt("IC2Hands_KnockIdx", 1, #SOUND_DOOR_KNOCK)
			ent:EmitSound(SOUND_DOOR_KNOCK[knockIdx], 80, SharedRandInt("IC2Hands_KnockPitch", 90, 110))
			ply:DoCustomAnimEvent(PLAYERANIMEVENT_CUSTOM_GESTURE, ACT_HL2MP_GESTURE_RANGE_ATTACK_FIST)
		end
		self:SetNextSecondaryFire(now + 0.35)
	end
end

--------------------------------------------------------------------------------
-- Think Loop (Predicted State Only; Carry Physics Runs in Server Tick)
--------------------------------------------------------------------------------

function SWEP:Think()
	local ply = self:GetOwner()
	if not IsValid(ply) then return end

	local now = CurTime()

	if self:GetCombatState() then
		local idleTime = self:GetIdleTimestamp()
		if idleTime > 0 and now > idleTime then
			local vm = ply:GetViewModel()
			if IsValid(vm) then
				local idleNum = SharedRandInt("IC2Hands_Idle", 1, 2, self:EntIndex())
				local seq = vm:LookupSequence("fists_idle_0" .. idleNum)
				if seq and seq >= 0 then
					vm:SendViewModelMatchingSequence(seq)
					self:QueueNextIdle()
				end
			end
		end

		local meleeTime = self:GetMeleeTimestamp()
		if meleeTime > 0 and now > meleeTime then
			self:SetMeleeTimestamp(0)
			if ply:Alive() then self:ProcessHit() end
		end

		local nextFire = self:GetNextPrimaryFire()
		if self:GetComboStreak() > 0 and now > (nextFire + self.ComboResetTime) then
			self:SetComboStreak(0)
		end

		if self:GetConsecutiveStrikes() > 0 and now > (nextFire + 1.35) then
			self:SetConsecutiveStrikes(0)
		end
	else
		local attackActive = ply:KeyDown(IN_ATTACK)
		if not attackActive and self:GetWaitAttackRelease() then
			self:SetWaitAttackRelease(false)
		end

		self:SyncHoldType()
	end
end

--------------------------------------------------------------------------------
-- Client ViewModel Handling (Hidden in Passive Mode, Smooth Wall-Tuck in Combat)
--------------------------------------------------------------------------------

if CLIENT then
	function SWEP:PreDrawViewModel()
		if not self:GetCombatState() then
			return true
		end
		if IC2 and IC2.IsViewModelHidden and IC2.IsViewModelHidden() then
			return true
		end

		return false
	end

	function SWEP:CalcViewModelView(vm, oldPos, oldAng, pos, ang)
		if not self:GetCombatState() then return pos, ang end
		if IC2 and IC2.IsViewModelHidden and IC2.IsViewModelHidden() then return pos, ang end

		local ply = self:GetOwner()
		if not IsValid(ply) then return pos, ang end

		local shootPos = ply:GetShootPos()
		TRACE_RAY.start = shootPos
		TRACE_RAY.endpos = shootPos + ply:GetAimVector() * 30
		TRACE_RAY.filter = ply
		util_TraceLine(TRACE_RAY)

		local targetTuck = TRACE_RAY_OUT.Hit and (1 - TRACE_RAY_OUT.Fraction) or 0
		local dt = math_Clamp(FrameTime(), 0.0001, 0.05)
		self.WallTuck = Lerp(1 - math_exp(-12 * dt), self.WallTuck or 0, targetTuck)

		if self.WallTuck > 0.005 then
			pos = pos - ang:Forward() * (self.WallTuck * 9) - ang:Up() * (self.WallTuck * 3.5)
		end

		return pos, ang
	end

	function SWEP:DrawWorldModel()
	end

	hook.Add("PreDrawPlayerHands", "IC2Hands_HidePassiveHands", function(_, _, _, wep)
		if IsValid(wep) and wep.IsIC2Hands and not wep:GetCombatState() then
			return true
		end
	end)
end

--------------------------------------------------------------------------------
-- Non-Destructive, Predicted Carry Speed Scaling (Never Overwrites Gamemode Speeds)
--------------------------------------------------------------------------------

hook.Add("SetupMove", "IC2Hands_CarrySpeed", function(ply, mv)
	local wep = ply:GetActiveWeapon()
	if not IsValid(wep) or not wep.IsIC2Hands then return end

	local carried = wep:GetCarriedEntity()
	if not IsValid(carried) then return end

	local mass = wep:GetCarriedMass()
	local mult = math_Clamp(1 - (mass / 240), 0.48, 0.88)

	mv:SetMaxSpeed(mv:GetMaxSpeed() * mult)
	mv:SetMaxClientSpeed(mv:GetMaxClientSpeed() * mult)
end)

--------------------------------------------------------------------------------
-- Server Hooks: Tick-Synced Carry Physics, Complete Cleanup & Optional Loadout
--------------------------------------------------------------------------------

if SERVER then
	hook.Add("Tick", "IC2Hands_CarryPhysicsTick", function()
		for wep in pairs(ACTIVE_CARRY) do
			if not IsValid(wep) then
				ACTIVE_CARRY[wep] = nil
				continue
			end

			local ply = wep:GetOwner()
			if not IsValid(ply) or not ply:Alive() or ply:GetActiveWeapon() ~= wep or not IsValid(wep.HeldEntity) then
				wep:ReleaseObject(false)
				continue
			end

			if ply:InVehicle() then
				wep:ReleaseObject(false)
				continue
			end

			if not ply:KeyDown(IN_ATTACK) then
				wep:ReleaseObject(false)
				continue
			end

			wep:MaintainObjectPhysics()
		end
	end)

	local function ReleasePlayerHands(ply)
		if not IsValid(ply) then return end

		local active = ply:GetActiveWeapon()
		if IsValid(active) and active.IsIC2Hands and active.ReleaseObject then
			active:SetMeleeTimestamp(0)
			active:ReleaseObject(false)
		end

		for wep in pairs(ACTIVE_CARRY) do
			if not IsValid(wep) then
				ACTIVE_CARRY[wep] = nil
			elseif wep:GetOwner() == ply then
				wep:ReleaseObject(false)
			end
		end
	end

	hook.Add("PlayerDeath", "IC2Hands_DeathCleanup", ReleasePlayerHands)
	hook.Add("PlayerSilentDeath", "IC2Hands_SilentDeathCleanup", ReleasePlayerHands)
	hook.Add("PlayerDisconnected", "IC2Hands_DisconnectCleanup", ReleasePlayerHands)

	hook.Add("PhysgunPickup", "IC2Hands_PhysgunPickupGuard", function(ply, ent)
		if not IsValid(ent) then return end

		local holder = ent._IC2_HeldBy
		if not IsValid(holder) then return end

		local holderPly = holder:GetOwner()
		if not IsValid(holderPly) or holderPly ~= ply then return false end
	end)

	hook.Add("PlayerLoadout", "IC2Hands_PlayerLoadout", function(ply)
		local mode = CV_LOADOUT:GetInt()
		if mode <= 0 then return end
		if mode == 1 and engine.ActiveGamemode() ~= "sandbox" then return end

		if IsValid(ply) and not ply:HasWeapon(SWEP_CLASS) then
			ply:Give(SWEP_CLASS)
		end
	end)
end
