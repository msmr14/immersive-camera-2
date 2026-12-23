local I = IC2._I

local SYNC_INTERVAL = 0.25
local SLIDER_DEBOUNCE_DELAY = 0.12
local EDIT_SYNC_GRACE = 0.55
local RESET_REBUILD_DELAY = 0.08
local VERSION_COLOR = Color(90, 90, 90, 220)

local LOCALES = {
	en = {
		Cat = "Immersive",
		Name = "Camera Settings",
		Header = "Immersive Camera 2",
		ServerGroup = "Server Settings",
		ServerHint = "Server settings can only be changed in Singleplayer, by the Host, or by SuperAdmins.",
		Global = "Global Enable",
		GlobalDesc = "Enable or disable Immersive Camera 2 globally.",
		ADS = "Disable on ADS",
		ADSDesc = "Blend to default camera when aiming down sights (ARC9, ArcCW, TFA, CW2, MW, M9K).",
		HandsOnly = "Hands / Fists Only",
		HandsOnlyDesc = "Activate immersive camera only while holding hands or fists.",
		HandsMaxMass = "Hands Max Carry Mass (kg)",
		HandsMaxMassDesc = "Maximum prop weight players can pick up with IC2 Hands.",
		HandsLoadout = "Auto-Give IC2 Hands on Spawn",
		HandsLoadoutDesc = "Automatically equip players with IC2 Hands on spawn.",
		HandsLoadoutOff = "Off",
		HandsLoadoutSandbox = "Sandbox Only",
		HandsLoadoutAll = "All Gamemodes",
		HandsAllowPush = "Allow Player Push (Shift + LMB)",
		HandsAllowPushDesc = "Allow pushing other players using IC2 Hands.",
		HandsDoorKick = "Allow Door Kick",
		HandsDoorKickDesc = "Allow kicking open closed doors with IC2 Hands.",
		ViewGroup = "Camera & Visibility",
		Realism = "Full Realism (Head Rotation)",
		RealismDesc = "Blend organic head bone tilt on top of your aim. Uncheck to stabilize rotation.",
		HideHead = "Hide Player Head",
		HideHeadDesc = "Hides head only in first-person pass (keeps shadows and mirrors intact). Uncheck for JMod helmets.",
		HideVM = "Hide Weapon Viewmodel",
		HideVMDesc = "Hides floating 1st-person viewmodel so you see your 3D body. Automatically pauses for VManip.",
		DrawDot = "Draw Center Dot",
		DrawDotDesc = "Draw a crisp world-aligned aiming dot.",
		DotSize = "Dot Size",
		DotSizeDesc = "Size of the aiming dot in pixels.",
		RealismGroup = "Realism & Dynamics",
		LandingDip = "Landing Impact Shock",
		LandingDipDesc = "Smooth shock absorption dip when hitting the ground.",
		RollLean = "Dynamic Lean & Roll",
		RollLeanDesc = "Camera rolls naturally into turns and strafes.",
		Breathing = "Organic Breathing Sway",
		BreathingDesc = "Subtle idle chest breathing motion.",
		GForce = "Neck Inertia (G-Force)",
		GForceDesc = "Camera pitches subtly under real forward acceleration and braking.",
		FootstepBob = "Cadence Footstep Bob",
		FootstepBobDesc = "Rhythmic step motion synchronized with movement speed.",
		SpeedFOV = "Dynamic Sprint FOV",
		SpeedFOVDesc = "Subtle field of view expansion during high-speed movement or falling.",
		Flinch = "Directional Damage Flinch",
		FlinchDesc = "Camera recoils away from incoming damage direction.",
		Saccades = "Micro Eye Saccades",
		SaccadesDesc = "Subtle idle eye focus shifts while standing still.",
		Heartbeat = "Critical Health Pulse",
		HeartbeatDesc = "Tunnel vision, crimson vignette, and heartbeat pulse below 25 HP.",
		WindRush = "Velocity Wind Rush",
		WindRushDesc = "Dynamic looped wind rushing audio at high speeds or falling.",
		TuningGroup = "Tuning & Offsets",
		Smooth = "Camera Smoothing",
		SmoothDesc = "Higher = snappier camera. Lower = smoother.",
		Transition = "Transition Speed",
		TransitionDesc = "How fast the camera blends in and out.",
		FovScale = "FOV Scale",
		FovScaleDesc = "Multiplier applied to camera FOV (1.0 = default).",
		ZNear = "Near Clip (ZNear)",
		ZNearDesc = "Near clip plane distance. Lower if seeing inside your chest; higher reduces Z-fighting.",
		OffsetX = "Offset X (Forward/Back)",
		OffsetXDesc = "Moves the camera forward or backward.",
		OffsetY = "Offset Y (Left/Right)",
		OffsetYDesc = "Moves the camera left or right.",
		OffsetZ = "Offset Z (Up/Down)",
		OffsetZDesc = "Moves the camera up or down.",
		Reset = "Reset Client Settings",
	},
	ru = {
		Cat = "Иммерсивность",
		Name = "Настройки камеры",
		Header = "Immersive Camera 2",
		ServerGroup = "Серверные настройки",
		ServerHint = "Серверные настройки доступны в одиночной игре, хосту сервера или SuperAdmin.",
		Global = "Включить глобально",
		GlobalDesc = "Включить или выключить модификацию глобально.",
		ADS = "Отключать в прицеле (ADS)",
		ADSDesc = "Плавно возвращает обычную камеру в прицеле (ARC9, ArcCW, TFA, CW2, MW, M9K).",
		HandsOnly = "Только с руками / кулаками",
		HandsOnlyDesc = "Включать иммерсивную камеру только когда в руках кулаки или руки.",
		HandsMaxMass = "Макс. вес переноски рук (кг)",
		HandsMaxMassDesc = "Максимальная масса пропов, которые можно поднимать руками IC2.",
		HandsLoadout = "Выдавать руки IC2 при спавне",
		HandsLoadoutDesc = "Автоматически выдавать игрокам оружие IC2 Hands при возрождении.",
		HandsLoadoutOff = "Выкл",
		HandsLoadoutSandbox = "Только Sandbox",
		HandsLoadoutAll = "Все режимы",
		HandsAllowPush = "Разрешить толчок (Shift + ЛКМ)",
		HandsAllowPushDesc = "Разрешить отталкивать других игроков руками IC2.",
		HandsDoorKick = "Разрешить выбивание дверей",
		HandsDoorKickDesc = "Разрешить открывать закрытые двери ударом рук IC2.",
		ViewGroup = "Камера и видимость",
		Realism = "Полный реализм (наклон головы)",
		RealismDesc = "Накладывает живой наклон кости головы поверх обзора. Выключите для стабилизации.",
		HideHead = "Скрывать голову игрока",
		HideHeadDesc = "Скрывает голову только от 1-го лица (тень и зеркала сохраняются). Отключите для шлемов JMod.",
		HideVM = "Скрывать Viewmodel оружия",
		HideVMDesc = "Скрывает дублирующиеся руки от 1-го лица (автоматически уступает VManip).",
		DrawDot = "Показывать точку прицела",
		DrawDotDesc = "Рисует аккуратную точку в реальной точке прицеливания.",
		DotSize = "Размер точки",
		DotSizeDesc = "Размер точки прицела в пикселях.",
		RealismGroup = "Реализм и динамика",
		LandingDip = "Амортизация при приземлении",
		LandingDipDesc = "Плавное проседание камеры при приземлении с высоты.",
		RollLean = "Наклон при поворотах и стрейфе",
		RollLeanDesc = "Естественный крен камеры при поворотах и боковом движении.",
		Breathing = "Органическое дыхание",
		BreathingDesc = "Мягкое покачивание от дыхания в покое.",
		GForce = "Инерция шеи (перегрузки)",
		GForceDesc = "Отклонение головы при реальном разгоне и резком торможении.",
		FootstepBob = "Анатомический шаг",
		FootstepBobDesc = "Ритмичное смещение камеры, синхронизированное со скоростью бега.",
		SpeedFOV = "Динамический FOV при спринте",
		SpeedFOVDesc = "Лёгкое расширение угла обзора на высокой скорости и при падении.",
		Flinch = "Направленный шок от урона",
		FlinchDesc = "Отдача камеры в сторону от источника полученного урона.",
		Saccades = "Микросаккады глаз",
		SaccadesDesc = "Естественные микро-смещения взгляда в покое.",
		Heartbeat = "Пульсация при низком HP",
		HeartbeatDesc = "Туннельное зрение, виньетка и стук сердца при здоровье ниже 25 HP.",
		WindRush = "Шум ветра на скорости",
		WindRushDesc = "Нарастающий зацикленный шум ветра при падении и сверхбыстром движении.",
		TuningGroup = "Калибровка и смещения",
		Smooth = "Сглаживание камеры",
		SmoothDesc = "Больше = отзывчивее. Меньше = плавнее.",
		Transition = "Скорость перехода",
		TransitionDesc = "Как быстро камера входит и выходит из иммерсивного режима.",
		FovScale = "Масштаб FOV",
		FovScaleDesc = "Множитель поля зрения (1.0 = стандарт).",
		ZNear = "Ближняя плоскость (ZNear)",
		ZNearDesc = "Уменьшите, если клипает грудь; увеличьте, если мерцают дальние текстуры (Z-fighting).",
		OffsetX = "Смещение X (Вперёд/Назад)",
		OffsetXDesc = "Двигает камеру вперёд или назад.",
		OffsetY = "Смещение Y (Влево/Вправо)",
		OffsetYDesc = "Двигает камеру влево или вправо.",
		OffsetZ = "Смещение Z (Вверх/Вниз)",
		OffsetZDesc = "Двигает камеру вверх или вниз.",
		Reset = "Сбросить клиентские настройки",
	},
}

local function getLocale()
	local lang = GetConVar("gmod_language")
	if lang and lang:GetString() == "ru" then
		return LOCALES.ru
	end

	return LOCALES.en
end

local function canEditServerSettings()
	if game.SinglePlayer() then return true end
	local ply = LocalPlayer()

	return IsValid(ply) and (ply:IsSuperAdmin() or ply:IsListenServerHost())
end

local function setSliderEnabled(slider, enabled)
	slider:SetEnabled(enabled)
	if IsValid(slider.Slider) then
		slider.Slider:SetEnabled(enabled)
	end
	if IsValid(slider.TextArea) then
		slider.TextArea:SetEnabled(enabled)
		slider.TextArea:SetEditable(enabled)
	end
	if IsValid(slider.Scratch) then
		slider.Scratch:SetEnabled(enabled)
	end
end

local function addSectionHeader(panel, text)
	local spacer = vgui.Create("DPanel")
	spacer:SetTall(8)
	spacer:SetPaintBackground(false)
	panel:AddItem(spacer)

	local header = vgui.Create("DLabel")
	header:SetText("— " .. text .. " —")
	header:SetFont("DermaDefaultBold")
	header:SetDark(true)
	header:SizeToContents()
	panel:AddItem(header)
end

local function addServerCheckBox(panel, label, spec, state)
	local cb = vgui.Create("DCheckBoxLabel")
	cb:SetText(label)
	cb:SetDark(true)
	cb:SetChecked(spec.cvar:GetBool())
	cb:SetEnabled(state.canEdit)
	if IsValid(cb.Button) then
		cb.Button:SetEnabled(state.canEdit)
	end
	cb:SizeToContents()

	local entry = {
		kind = "bool",
		control = cb,
		spec = spec,
		ignoreSyncUntil = 0,
	}

	cb.OnChange = function(_, val)
		if state.suppressNet or not state.canEdit then return end
		entry.ignoreSyncUntil = RealTime() + EDIT_SYNC_GRACE
		I.SendServerConVar(spec.name, val and true or false)
	end

	panel:AddItem(cb)
	state.controls[#state.controls + 1] = entry

	return cb
end

local function addServerNumSlider(panel, label, spec, decimals, state)
	local minVal = spec.min or 10
	local maxVal = spec.max or 500
	local defaultVal = tonumber(spec.default) or minVal
	local initialVal = math.Clamp(math.Round(spec.cvar:GetFloat(), decimals), minVal, maxVal)

	local slider = vgui.Create("DNumSlider")
	slider:SetText(label)
	slider:SetDark(true)
	slider:SetMinMax(minVal, maxVal)
	slider:SetDecimals(decimals)
	slider:SetDefaultValue(defaultVal)

	state.suppressNet = true
	slider:SetValue(initialVal)
	state.suppressNet = false

	setSliderEnabled(slider, state.canEdit)
	slider:SizeToContents()

	local timerName = "IC2_MenuDebounce_" .. spec.name
	timer.Remove(timerName)

	local entry = {
		kind = "float",
		control = slider,
		spec = spec,
		decimals = decimals,
		timerName = timerName,
		ignoreSyncUntil = 0,
	}

	slider.OnValueChanged = function(_, rawVal)
		if state.suppressNet or not state.canEdit then return end
		local rounded = math.Clamp(math.Round(rawVal, decimals), minVal, maxVal)
		entry.ignoreSyncUntil = RealTime() + EDIT_SYNC_GRACE
		timer.Create(timerName, SLIDER_DEBOUNCE_DELAY, 1, function()
			if not canEditServerSettings() then return end
			entry.ignoreSyncUntil = RealTime() + EDIT_SYNC_GRACE
			I.SendServerConVar(spec.name, rounded)
		end)
	end

	panel:AddItem(slider)
	state.controls[#state.controls + 1] = entry

	return slider
end

local function addServerComboBox(panel, label, spec, choices, state)
	local wrap = vgui.Create("DPanel")
	wrap:SetPaintBackground(false)
	wrap:SetTall(42)

	local lbl = vgui.Create("DLabel", wrap)
	lbl:SetText(label)
	lbl:SetDark(true)
	lbl:Dock(TOP)
	lbl:SetTall(18)

	local combo = vgui.Create("DComboBox", wrap)
	combo:Dock(TOP)
	combo:SetTall(22)
	combo:SetSortItems(false)

	local dataToIndex = {}
	for idx = 1, #choices do
		local item = choices[idx]
		combo:AddChoice(item.label, item.value)
		dataToIndex[item.value] = idx
	end

	local initial = math.Clamp(spec.cvar:GetInt(), spec.min or 0, spec.max or 2)
	state.suppressNet = true
	combo:ChooseOptionID(dataToIndex[initial] or 1)
	state.suppressNet = false

	combo:SetEnabled(state.canEdit)

	local entry = {
		kind = "int_combo",
		control = combo,
		spec = spec,
		dataToIndex = dataToIndex,
		ignoreSyncUntil = 0,
	}

	combo.OnSelect = function(_, _, _, data)
		if state.suppressNet or not state.canEdit then return end
		local val = math.Clamp(tonumber(data) or (spec.min or 0), spec.min or 0, spec.max or 2)
		entry.ignoreSyncUntil = RealTime() + EDIT_SYNC_GRACE
		I.SendServerConVar(spec.name, val)
	end

	panel:AddItem(wrap)
	state.controls[#state.controls + 1] = entry

	return combo
end

local function updateHintVisibility(panel, hintLabel, showHint)
	if not IsValid(hintLabel) then return end
	local parent = hintLabel:GetParent()
	if IsValid(parent) and parent ~= panel then
		parent:SetVisible(showHint)
	end
	hintLabel:SetVisible(showHint)
	panel:InvalidateLayout(true)
end

local function syncServerControls(panel, state)
	local now = RealTime()
	local canEdit = canEditServerSettings()
	local permChanged = canEdit ~= state.canEdit
	state.canEdit = canEdit

	if permChanged then
		updateHintVisibility(panel, state.hintLabel, not canEdit)
	end

	for i = 1, #state.controls do
		local entry = state.controls[i]
		local ctrl = entry.control
		local spec = entry.spec

		if IsValid(ctrl) and spec and spec.cvar then
			if permChanged then
				if entry.kind == "bool" then
					ctrl:SetEnabled(canEdit)
					if IsValid(ctrl.Button) then
						ctrl.Button:SetEnabled(canEdit)
					end
				elseif entry.kind == "float" then
					setSliderEnabled(ctrl, canEdit)
				elseif entry.kind == "int_combo" then
					ctrl:SetEnabled(canEdit)
					if not canEdit and ctrl:IsMenuOpen() then
						ctrl:CloseMenu()
					end
				end
			end

			if now < entry.ignoreSyncUntil then
				continue
			end

			if entry.kind == "bool" then
				local live = spec.cvar:GetBool()
				if ctrl:GetChecked() ~= live then
					state.suppressNet = true
					ctrl:SetChecked(live)
					state.suppressNet = false
				end
			elseif entry.kind == "float" then
				if not ctrl:IsEditing() and not timer.Exists(entry.timerName) then
					local minVal = spec.min or 10
					local maxVal = spec.max or 500
					local live = math.Clamp(math.Round(spec.cvar:GetFloat(), entry.decimals), minVal, maxVal)
					local shown = math.Round(ctrl:GetValue(), entry.decimals)
					if math.abs(shown - live) > 0.001 then
						state.suppressNet = true
						ctrl:SetValue(live)
						state.suppressNet = false
					end
				end
			elseif entry.kind == "int_combo" then
				if not ctrl:IsMenuOpen() then
					local live = math.Clamp(spec.cvar:GetInt(), spec.min or 0, spec.max or 2)
					local targetId = entry.dataToIndex[live] or 1
					if ctrl:GetSelectedID() ~= targetId then
						state.suppressNet = true
						ctrl:ChooseOptionID(targetId)
						state.suppressNet = false
					end
				end
			end
		end
	end
end

local function populateIC2Panel(panel)
	panel:ClearControls()

	local L = getLocale()
	local sv = I.SV_CVARS
	local b = I.BOUNDS

	local state = {
		canEdit = canEditServerSettings(),
		suppressNet = false,
		nextSync = 0,
		controls = {},
		hintLabel = nil,
	}

	local title = vgui.Create("DLabel")
	title:SetText(L.Header)
	title:SetFont("DermaLarge")
	title:SetDark(true)
	title:SizeToContents()
	panel:AddItem(title)

	addSectionHeader(panel, L.ServerGroup)

	addServerCheckBox(panel, L.Global, sv.enable, state)
	panel:ControlHelp(L.GlobalDesc)

	addServerCheckBox(panel, L.ADS, sv.ads, state)
	panel:ControlHelp(L.ADSDesc)

	addServerCheckBox(panel, L.HandsOnly, sv.hands_only, state)
	panel:ControlHelp(L.HandsOnlyDesc)

	addServerNumSlider(panel, L.HandsMaxMass, sv.hands_max_mass, 0, state)
	panel:ControlHelp(L.HandsMaxMassDesc)

	addServerComboBox(panel, L.HandsLoadout, sv.hands_loadout, {
		{label = L.HandsLoadoutOff, value = 0},
		{label = L.HandsLoadoutSandbox, value = 1},
		{label = L.HandsLoadoutAll, value = 2},
	}, state)
	panel:ControlHelp(L.HandsLoadoutDesc)

	addServerCheckBox(panel, L.HandsAllowPush, sv.hands_allow_push, state)
	panel:ControlHelp(L.HandsAllowPushDesc)

	addServerCheckBox(panel, L.HandsDoorKick, sv.hands_door_kick, state)
	panel:ControlHelp(L.HandsDoorKickDesc)

	state.hintLabel = panel:ControlHelp(L.ServerHint)
	updateHintVisibility(panel, state.hintLabel, not state.canEdit)

	addSectionHeader(panel, L.ViewGroup)

	panel:CheckBox(L.Realism, "cl_immersive_cam_realism")
	panel:ControlHelp(L.RealismDesc)

	panel:CheckBox(L.HideHead, "cl_immersive_cam_hide_head")
	panel:ControlHelp(L.HideHeadDesc)

	panel:CheckBox(L.HideVM, "cl_immersive_cam_hide_viewmodel")
	panel:ControlHelp(L.HideVMDesc)

	panel:CheckBox(L.DrawDot, "cl_immersive_cam_draw_dot")
	panel:ControlHelp(L.DrawDotDesc)

	panel:NumSlider(L.DotSize, "cl_immersive_cam_dot_size", b.dot_size_min, b.dot_size_max, 0)
	panel:ControlHelp(L.DotSizeDesc)

	addSectionHeader(panel, L.RealismGroup)

	panel:CheckBox(L.LandingDip, "cl_immersive_cam_landing_dip")
	panel:ControlHelp(L.LandingDipDesc)

	panel:CheckBox(L.RollLean, "cl_immersive_cam_roll_lean")
	panel:ControlHelp(L.RollLeanDesc)

	panel:CheckBox(L.Breathing, "cl_immersive_cam_breathing")
	panel:ControlHelp(L.BreathingDesc)

	panel:CheckBox(L.GForce, "cl_immersive_cam_gforce")
	panel:ControlHelp(L.GForceDesc)

	panel:CheckBox(L.FootstepBob, "cl_immersive_cam_footstep_bob")
	panel:ControlHelp(L.FootstepBobDesc)

	panel:CheckBox(L.SpeedFOV, "cl_immersive_cam_speed_fov")
	panel:ControlHelp(L.SpeedFOVDesc)

	panel:CheckBox(L.Flinch, "cl_immersive_cam_flinch")
	panel:ControlHelp(L.FlinchDesc)

	panel:CheckBox(L.Saccades, "cl_immersive_cam_saccades")
	panel:ControlHelp(L.SaccadesDesc)

	panel:CheckBox(L.Heartbeat, "cl_immersive_cam_heartbeat")
	panel:ControlHelp(L.HeartbeatDesc)

	panel:CheckBox(L.WindRush, "cl_immersive_cam_wind_rush")
	panel:ControlHelp(L.WindRushDesc)

	addSectionHeader(panel, L.TuningGroup)

	panel:NumSlider(L.Smooth, "cl_immersive_cam_smooth", b.smooth_min, b.smooth_max, 0)
	panel:ControlHelp(L.SmoothDesc)

	panel:NumSlider(L.Transition, "cl_immersive_cam_transition", b.transition_min, b.transition_max, 1)
	panel:ControlHelp(L.TransitionDesc)

	panel:NumSlider(L.FovScale, "cl_immersive_cam_fov_scale", b.fov_scale_min, b.fov_scale_max, 2)
	panel:ControlHelp(L.FovScaleDesc)

	panel:NumSlider(L.ZNear, "cl_immersive_cam_znear", b.znear_min, b.znear_max, 2)
	panel:ControlHelp(L.ZNearDesc)

	panel:NumSlider(L.OffsetX, "cl_immersive_cam_offset_x", b.offset_min, b.offset_max, 1)
	panel:ControlHelp(L.OffsetXDesc)

	panel:NumSlider(L.OffsetY, "cl_immersive_cam_offset_y", b.offset_min, b.offset_max, 1)
	panel:ControlHelp(L.OffsetYDesc)

	panel:NumSlider(L.OffsetZ, "cl_immersive_cam_offset_z", b.offset_min, b.offset_max, 1)
	panel:ControlHelp(L.OffsetZDesc)

	local spacer = vgui.Create("DPanel")
	spacer:SetTall(10)
	spacer:SetPaintBackground(false)
	panel:AddItem(spacer)

	local resetBtn = vgui.Create("DButton")
	resetBtn:SetText(L.Reset)
	resetBtn:SetTall(30)
	resetBtn.DoClick = function()
		I.ResetClientConfigBatch()
		timer.Simple(RESET_REBUILD_DELAY, function()
			if IsValid(panel) then
				populateIC2Panel(panel)
			end
		end)
	end
	panel:AddItem(resetBtn)

	local verLabel = vgui.Create("DLabel")
	verLabel:SetText("v" .. (IC2.Version or "3.1.0"))
	verLabel:SetFont("DermaDefault")
	verLabel:SetTextColor(VERSION_COLOR)
	verLabel:SetContentAlignment(6)
	panel:AddItem(verLabel)

	if panel._IC2_BaseThink == nil then
		panel._IC2_BaseThink = panel.Think or false
	end

	panel.Think = function(self)
		local baseThink = self._IC2_BaseThink
		if baseThink then
			baseThink(self)
		end

		if not self:IsVisible() then return end

		local now = RealTime()
		if now < state.nextSync then return end
		state.nextSync = now + SYNC_INTERVAL

		syncServerControls(self, state)
	end
end

hook.Add("AddToolMenuCategories", "IC2_MenuCategory", function()
	spawnmenu.AddToolCategory("Options", "Immersive_Cam", getLocale().Cat)
end)

hook.Add("PopulateToolMenu", "IC2_Menu", function()
	spawnmenu.AddToolMenuOption("Options", "Immersive_Cam", "IC2_Settings", getLocale().Name, nil, nil, populateIC2Panel)
end)
