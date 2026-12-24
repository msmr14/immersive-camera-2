return {
	groupName = "ic2",
	cases = {
		{
			name = "IC2 namespace and version are loaded",
			func = function()
				expect(IC2).to.exist()
				expect(IC2.Version).to.equal("3.1.0")
			end,
		},
		{
			name = "Net message names are defined",
			func = function()
				expect(IC2._I.NET.FLINCH).to.equal("IC2_DamageFlinch")
				expect(IC2._I.NET.SET_SV_CVAR).to.equal("IC2_SetServerConVar")
				expect(IC2._I.NET.SET_FLINCH_SUB).to.equal("IC2_SetFlinchSub")
			end,
		},
		{
			name = "Bounds are ordered and cvar types are distinct",
			func = function()
				expect(IC2._I.BOUNDS.offset_min < IC2._I.BOUNDS.offset_max).to.equal(true)
				expect(IC2._I.SV_CVAR_TYPES.bool).to.equal(0)
				expect(IC2._I.SV_CVAR_TYPES.int).to.equal(1)
				expect(IC2._I.SV_CVAR_TYPES.float).to.equal(2)
			end,
		},
		{
			name = "Spawnmenu option has no legacy empty arguments",
			func = function()
				local content = file.Read("ic2/cl_menu.lua", "LUA") or ""
				local legacyCall = "spawnmenu.AddToolMenuOption(\"Options\", \"Immersive_Cam\", \"IC2_Settings\", getLocale().Name, \"\", \"\", populateIC2Panel)"
				expect(string.find(content, legacyCall, 1, true) ~= nil).to.equal(false)
			end,
		},
		{
			name = "Scheduled melee hit does not execute for a dead owner",
			func = function()
				local content = file.Read("weapons/ic2_hands.lua", "LUA") or ""
				local thinkPos = string.find(content, "function SWEP:Think()", 1, true)
				expect(thinkPos ~= nil).to.equal(true)
				local thinkBlock = string.sub(content, thinkPos, thinkPos + 900)
				expect(string.find(thinkBlock, "ply:Alive()", 1, true) ~= nil).to.equal(true)
				expect(string.find(thinkBlock, "self:ProcessHit()", 1, true) ~= nil).to.equal(true)
				local cleanupPos = string.find(content, "local function ReleasePlayerHands(ply)", 1, true)
				expect(cleanupPos ~= nil).to.equal(true)
				local cleanupBlock = string.sub(content, cleanupPos, cleanupPos + 450)
				expect(string.find(cleanupBlock, "active:SetMeleeTimestamp(0)", 1, true) ~= nil).to.equal(true)
			end,
		},
		{
			name = "Carry is released when the owner enters a vehicle",
			func = function()
				local content = file.Read("weapons/ic2_hands.lua", "LUA") or ""
				local tickPos = string.find(content, "IC2Hands_CarryPhysicsTick", 1, true)
				expect(tickPos ~= nil).to.equal(true)
				local tickBlock = string.sub(content, tickPos, tickPos + 700)
				expect(string.find(tickBlock, "ply:InVehicle()", 1, true) ~= nil).to.equal(true)
				expect(string.find(tickBlock, "wep:ReleaseObject(false)", 1, true) ~= nil).to.equal(true)
			end,
		},
		{
			name = "SetCarrying routes through pickup eligibility",
			func = function()
				local content = file.Read("weapons/ic2_hands.lua", "LUA") or ""
				expect(string.find(content, "SWEP.SetCarrying = SWEP.GrabObject", 1, true) == nil).to.equal(true)
				local carryingPos = string.find(content, "function SWEP:SetCarrying(", 1, true)
				expect(carryingPos ~= nil).to.equal(true)
				local carryingBlock = string.sub(content, carryingPos, carryingPos + 400)
				expect(string.find(carryingBlock, "IsEligibleForPickup", 1, true) ~= nil).to.equal(true)
				expect(string.find(carryingBlock, "GrabObject", 1, true) ~= nil).to.equal(true)
			end,
		},
		{
			name = "Collision restore timer stops after bounded attempts",
			func = function()
				local content = file.Read("weapons/ic2_hands.lua", "LUA") or ""
				expect(string.find(content, "COL_RESTORE_MAX_ATTEMPTS", 1, true) ~= nil).to.equal(true)
				local restorePos = string.find(content, "local function RestoreCollisionSafe", 1, true)
				expect(restorePos ~= nil).to.equal(true)
				local restoreBlock = string.sub(content, restorePos, restorePos + 1400)
				expect(string.find(restoreBlock, "timer.Create(timerID, COL_RESTORE_INTERVAL", 1, true) ~= nil).to.equal(true)
				expect(string.find(restoreBlock, "attempts = attempts + 1", 1, true) ~= nil).to.equal(true)
				expect(string.find(restoreBlock, "COL_RESTORE_MAX_ATTEMPTS", 1, true) ~= nil).to.equal(true)
			end,
		},
		{
			name = "Flinch receiver rejects non-finite and negative damage",
			func = function()
				local content = file.Read("ic2/cl_camera.lua", "LUA") or ""
				local flinchPos = string.find(content, "net.Receive(NET.FLINCH,", 1, true)
				expect(flinchPos ~= nil).to.equal(true)
				local flinchBlock = string.sub(content, flinchPos, flinchPos + 350)
				expect(string.find(flinchBlock, "amount ~= amount", 1, true) ~= nil).to.equal(true)
				expect(string.find(flinchBlock, "math_huge", 1, true) ~= nil).to.equal(true)
				expect(string.find(flinchBlock, "amount < 0", 1, true) ~= nil).to.equal(true)
			end,
		},
		{
			name = "Ragdoll mass is recomputed each tick in MaintainObjectPhysics",
			func = function()
				local content = file.Read("weapons/ic2_hands.lua", "LUA") or ""
				local stalePattern = "local totalMass = self.HeldTotalMass or GetRagdollTotalMass(ent)"
				expect(string.find(content, stalePattern, 1, true) ~= nil).to.equal(false)
				local maintainPos = string.find(content, "function SWEP:MaintainObjectPhysics()", 1, true)
				expect(maintainPos ~= nil).to.equal(true)
				local maintainBlock = string.sub(content, maintainPos, maintainPos + 900)
				local recomputePattern = "self.HeldTotalMass = GetRagdollTotalMass(ent)"
				expect(string.find(maintainBlock, recomputePattern, 1, true) ~= nil).to.equal(true)
			end,
		},
		{
			name = "Carried mass network var syncs on ragdoll recompute in MaintainObjectPhysics",
			func = function()
				local content = file.Read("weapons/ic2_hands.lua", "LUA") or ""
				local maintainPos = string.find(content, "function SWEP:MaintainObjectPhysics()", 1, true)
				expect(maintainPos ~= nil).to.equal(true)
				local maintainBlock = string.sub(content, maintainPos, maintainPos + 1200)
				expect(string.find(maintainBlock, "self.HeldTotalMass = GetRagdollTotalMass(ent)", 1, true) ~= nil).to.equal(true)
				expect(string.find(maintainBlock, "self:GetCarriedMass() ~= totalMass", 1, true) ~= nil).to.equal(true)
				expect(string.find(maintainBlock, "self:SetCarriedMass(totalMass)", 1, true) ~= nil).to.equal(true)
			end,
		},
		{
			name = "Physgun pickup is blocked for props held by another player",
			func = function()
				local content = file.Read("weapons/ic2_hands.lua", "LUA") or ""
				local guardPos = string.find(content, "hook.Add(\"PhysgunPickup\", \"IC2Hands_PhysgunPickupGuard\"", 1, true)
				expect(guardPos ~= nil).to.equal(true)
				local serverPos = string.find(content, "IC2Hands_CarryPhysicsTick", 1, true)
				expect(serverPos ~= nil).to.equal(true)
				expect(guardPos > serverPos).to.equal(true)
				local guardBlock = string.sub(content, guardPos, guardPos + 450)
				expect(string.find(guardBlock, "_IC2_HeldBy", 1, true) ~= nil).to.equal(true)
				expect(string.find(guardBlock, "GetOwner()", 1, true) ~= nil).to.equal(true)
				expect(string.find(guardBlock, "~= ply", 1, true) ~= nil).to.equal(true)
				expect(string.find(guardBlock, "return false", 1, true) ~= nil).to.equal(true)
			end,
		},
		{
			name = "Hands convar fallback matches shared config help and limits",
			func = function()
				local content = file.Read("weapons/ic2_hands.lua", "LUA") or ""
				local oldMassHelp = "Maximum prop mass (kg) that can be carried with Hands"
				local oldPushHelp = "Allow shoving players with Shift + LMB in passive Hands"
				local oldDoorHelp = "Allow punching unlocked rotating doors open"
				local newMassHelp = "Maximum prop mass (kg) players can carry with IC2 Hands"
				local newPushHelp = "Allow shoving players with Shift + Primary Attack using IC2 Hands"
				local newDoorHelp = "Allow kicking closed doors open with IC2 Hands"
				expect(string.find(content, oldMassHelp, 1, true) == nil).to.equal(true)
				expect(string.find(content, oldPushHelp, 1, true) == nil).to.equal(true)
				expect(string.find(content, oldDoorHelp, 1, true) == nil).to.equal(true)
				expect(string.find(content, newMassHelp, 1, true) ~= nil).to.equal(true)
				expect(string.find(content, newPushHelp, 1, true) ~= nil).to.equal(true)
				expect(string.find(content, newDoorHelp, 1, true) ~= nil).to.equal(true)
				local createCall = "CreateConVar(name, defaultVal, SV_CVAR_FLAGS, helpText, minVal, maxVal)"
				expect(string.find(content, createCall, 1, true) ~= nil).to.equal(true)
			end,
		},
		{
			name = "Camera body hit eases out via camWeight target instead of instant blend cut",
			func = function()
				local content = file.Read("ic2/cl_camera.lua", "LUA") or ""
				expect(string.find(content, "BODY_TRACE_RADIUS_SQR", 1, true) == nil).to.equal(true)
				expect(string.find(content, "BODY_TRACE_TOP_Z", 1, true) == nil).to.equal(true)
				expect(string.find(content, "HEAD_CAMERA_MIN_DIST_SQR", 1, true) == nil).to.equal(true)
				expect(string.find(content, "local CAM_BLOCK_FADE_RATE = 6", 1, true) ~= nil).to.equal(true)
				expect(string.find(content, "camBlocked = false", 1, true) ~= nil).to.equal(true)
				expect(string.find(content, "blockFade = false", 1, true) ~= nil).to.equal(true)
				expect(string.find(content, "S.drawBody = S.camWeight > 0.05", 1, true) ~= nil).to.equal(true)
				local weightPos = string.find(content, "local target = canImmerse", 1, true)
				expect(weightPos ~= nil).to.equal(true)
				local weightBlock = string.sub(content, weightPos, weightPos + 600)
				expect(string.find(weightBlock, "S.camBlocked", 1, true) ~= nil).to.equal(true)
				expect(string.find(weightBlock, "CAM_BLOCK_FADE_RATE", 1, true) ~= nil).to.equal(true)
				expect(string.find(weightBlock, "S.blockFade", 1, true) ~= nil).to.equal(true)
				local guardPos = string.find(content, "if not noclip and (blend ~= 0 or S.camBlocked) then", 1, true)
				expect(guardPos ~= nil).to.equal(true)
				local tracePos = string.find(content, "if CAM_TRACE_OUT.StartSolid then", 1, true)
				expect(tracePos ~= nil and guardPos > weightPos and guardPos < tracePos).to.equal(true)
				local startBlock = string.sub(content, tracePos, tracePos + 250)
				expect(string.find(startBlock, "S.camBlocked = true", 1, true) ~= nil).to.equal(true)
				expect(string.find(startBlock, "blend = 0", 1, true) == nil).to.equal(true)
				expect(string.find(startBlock, "S.drawBody = false", 1, true) == nil).to.equal(true)
				expect(string.find(startBlock, "S.hideVM = false", 1, true) == nil).to.equal(true)
				local traceBlock = string.sub(content, tracePos, tracePos + 1500)
				expect(string.find(traceBlock, "ply:OBBMins()", 1, true) ~= nil).to.equal(true)
				expect(string.find(traceBlock, "ply:OBBMaxs()", 1, true) ~= nil).to.equal(true)
				expect(string.find(traceBlock, "obbMins.x - HULL_SIZE", 1, true) ~= nil).to.equal(true)
				expect(string.find(traceBlock, "obbMaxs.z + HULL_SIZE", 1, true) ~= nil).to.equal(true)
				expect(string.find(traceBlock, "S.camBlocked = true", 1, true) ~= nil).to.equal(true)
				expect(string.find(traceBlock, "S.camBlocked = false", 1, true) ~= nil).to.equal(true)
				local lerpPos = string.find(content, "lerpVectorInPlace(VIEW_DATA.origin", 1, true)
				expect(lerpPos ~= nil and lerpPos > tracePos).to.equal(true)
				local traceRegion = string.sub(content, tracePos, lerpPos)
				expect(string.find(traceRegion, "blend = 0", 1, true) == nil).to.equal(true)
				expect(string.find(traceRegion, "S.drawBody = false", 1, true) == nil).to.equal(true)
				expect(string.find(traceRegion, "S.hideVM = false", 1, true) == nil).to.equal(true)
				expect(string.find(traceRegion, "hitPos:DistToSqr(headPos)", 1, true) == nil).to.equal(true)
				local firstFallback = string.find(traceRegion, "hitPos = baseEyePos", 1, true)
				expect(firstFallback ~= nil).to.equal(true)
			end,
		},
		{
			name = "Punch damage to protected props is gated by CanPunchPushTarget",
			func = function()
				local content = file.Read("weapons/ic2_hands.lua", "LUA") or ""
				local guardPos = string.find(content, "local function CanPunchPushTarget(ply, target)", 1, true)
				expect(guardPos ~= nil).to.equal(true)
				local guardBlock = string.sub(content, guardPos, guardPos + 450)
				expect(string.find(guardBlock, "target.CPPICanPhysgun and not target:CPPICanPhysgun(ply)", 1, true) ~= nil).to.equal(true)
				expect(string.find(guardBlock, "hook.Run(\"PhysgunPickup\", ply, target)", 1, true) ~= nil).to.equal(true)
				local damagePos = string.find(content, "-- Entity damage", 1, true)
				expect(damagePos ~= nil).to.equal(true)
				local damageBlock = string.sub(content, damagePos, damagePos + 1050)
				expect(string.find(damageBlock, "target:TakeDamageInfo(info)", 1, true) ~= nil).to.equal(true)
				expect(string.find(damageBlock, "CanPunchPushTarget(ply, target)", 1, true) ~= nil).to.equal(true)
			end,
		},
		{
			name = "Hook targets are revalidated before pickup phys and shove velocity",
			func = function()
				local content = file.Read("weapons/ic2_hands.lua", "LUA") or ""
				local pickupPos = string.find(content, "function SWEP:IsEligibleForPickup(ent, physBone)", 1, true)
				expect(pickupPos ~= nil).to.equal(true)
				local pickupBlock = string.sub(content, pickupPos, pickupPos + 2000)
				local pickupHook = "hook.Run(\"PhysgunPickup\", ply, ent)"
				local firstHookPos = string.find(pickupBlock, pickupHook, 1, true)
				expect(firstHookPos ~= nil).to.equal(true)
				local secondHookPos = string.find(pickupBlock, pickupHook, firstHookPos + 1, true)
				expect(secondHookPos ~= nil).to.equal(true)
				local pickupGuard = "if not IsValid(ent) or not IsValid(ply) then return false end"
				local pickupGuardPos = string.find(pickupBlock, pickupGuard, 1, true)
				expect(pickupGuardPos ~= nil).to.equal(true)
				expect(pickupGuardPos > secondHookPos).to.equal(true)
				local physPos = string.find(pickupBlock, "ent:GetPhysicsObjectNum(physBone or 0)", 1, true)
				expect(physPos ~= nil).to.equal(true)
				expect(pickupGuardPos < physPos).to.equal(true)
				local shoveHookPos = string.find(content, "hook.Run(\"PlayerShouldTakeDamage\", ent, ply)", 1, true)
				expect(shoveHookPos ~= nil).to.equal(true)
				local shoveBlock = string.sub(content, shoveHookPos, shoveHookPos + 900)
				local shoveGuard = "if not IsValid(ent) or not IsValid(ply) then return end"
				local shoveGuardPos = string.find(shoveBlock, shoveGuard, 1, true)
				expect(shoveGuardPos ~= nil).to.equal(true)
				local velocityPos = string.find(shoveBlock, "ent:SetVelocity(", 1, true)
				expect(velocityPos ~= nil).to.equal(true)
				expect(shoveGuardPos < velocityPos).to.equal(true)
			end,
		},
		{
			name = "Ragdoll throw impulse uses held bone mass",
			func = function()
				local content = file.Read("weapons/ic2_hands.lua", "LUA") or ""
				local releasePos = string.find(content, "function SWEP:ReleaseObject(tossForward)", 1, true)
				expect(releasePos ~= nil).to.equal(true)
				local releaseBlock = string.sub(content, releasePos, releasePos + 1800)
				local oldImpulse = "phys:ApplyForceCenter((targetVel - curVel) * (math_min(totalMass, 90) * 0.35))"
				expect(string.find(releaseBlock, oldImpulse, 1, true) == nil).to.equal(true)
				local boneImpulse = "phys:ApplyForceCenter((targetVel - curVel) * math_max(phys:GetMass(), 1))"
				expect(string.find(releaseBlock, boneImpulse, 1, true) ~= nil).to.equal(true)
			end,
		},
		{
			name = "All ragdoll bones are woken every tick in MaintainObjectPhysics",
			func = function()
				local content = file.Read("weapons/ic2_hands.lua", "LUA") or ""
				local maintainPos = string.find(content, "function SWEP:MaintainObjectPhysics()", 1, true)
				expect(maintainPos ~= nil).to.equal(true)
				local maintainBlock = string.sub(content, maintainPos, maintainPos + 1400)
				local countPos = string.find(maintainBlock, "ent:GetPhysicsObjectCount()", 1, true)
				expect(countPos ~= nil).to.equal(true)
				local bonePos = string.find(maintainBlock, "ent:GetPhysicsObjectNum(i)", countPos or 1, true)
				expect(bonePos ~= nil).to.equal(true)
				local wakePos = string.find(maintainBlock, ":Wake()", bonePos or countPos or 1, true)
				expect(wakePos ~= nil).to.equal(true)
			end,
		},
		{
			name = "Eligibility sums multi-physics and welded prop mass",
			func = function()
				local content = file.Read("weapons/ic2_hands.lua", "LUA") or ""
				local pickupPos = string.find(content, "function SWEP:IsEligibleForPickup(ent, physBone)", 1, true)
				expect(pickupPos ~= nil).to.equal(true)
				local pickupBlock = string.sub(content, pickupPos, pickupPos + 3500)
				expect(string.find(pickupBlock, "local totalMass = GetRagdollTotalMass(ent)", 1, true) ~= nil).to.equal(true)
				expect(string.find(pickupBlock, "SERVER and constraint.HasConstraints(ent)", 1, true) ~= nil).to.equal(true)
				expect(string.find(pickupBlock, "constraint.GetAllConstrainedEntities(ent)", 1, true) ~= nil).to.equal(true)
				expect(string.find(pickupBlock, "linkedEnt ~= ent", 1, true) ~= nil).to.equal(true)
				expect(string.find(pickupBlock, "totalMass = totalMass + GetRagdollTotalMass(linkedEnt)", 1, true) ~= nil).to.equal(true)
				expect(string.find(pickupBlock, "totalMass > maxMass", 1, true) ~= nil).to.equal(true)
				expect(string.find(pickupBlock, "elseif phys:GetMass() > maxMass", 1, true) == nil).to.equal(true)
			end,
		},
	},
}
