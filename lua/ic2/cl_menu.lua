local I = IC2._I
local isAdminForConfig = I.IsAdminForConfig

local SYNC_INTERVAL = 0.25
local SLIDER_DEBOUNCE_DELAY = 0.12
local EDIT_SYNC_GRACE = 0.55
local VERSION_COLOR = Color(90, 90, 90, 220)
local nextStateId = 0
local activeMenuFrame = nil
local camiHasAccess = false
local nextCamiCheck = 0
local shuttingDown = false

hook.Add("ShutDown", "IC2_MenuShutDown", function()
	shuttingDown = true
end)

local LOCALES = {
	en = {
		Cat = "Immersive",
		Name = "Camera Settings",
		Header = "Immersive Camera 2",
		PresetGroup = "Quick Presets",
		PresetComfort = "Comfort (Low Motion)",
		PresetTactical = "Tactical (Balanced)",
		PresetBodycam = "Bodycam (All Effects)",
		BlacklistGroup = "Weapon Blacklist",
		BlacklistNone = "No active weapon equipped.",
		BlacklistAdd = "Blacklist Current Weapon: ",
		BlacklistRemove = "Remove from Blacklist: ",
		ServerGroup = "Server Settings",
		ServerHint = "Server settings require Singleplayer, Host, SuperAdmin, or CAMI IC2_Config.",
		Global = "Global Enable",
		GlobalDesc = "Enable or disable Immersive Camera 2 for all players.",
		ADS = "Disable on ADS",
		ADSDesc = "Return to default camera while aiming (ARC9, TacRP, ArcCW, TFA, CW2, MW, FAS2, Crossbow).",
		HandsOnly = "Hands / Fists Only",
		HandsOnlyDesc = "Activate immersive camera only while holding hands, fists, keys, or unarmed SWEPs.",
		HandsMaxMass = "Hands Max Prop Mass (kg)",
		HandsMaxMassDesc = "Max prop mass for IC2 Hands (ragdolls allow 1.6x this limit).",
		HandsLoadout = "Auto-Give IC2 Hands on Spawn",
		HandsLoadoutDesc = "Automatically give players the Hands SWEP on spawn.",
		HandsLoadoutOff = "Off",
		HandsLoadoutSandbox = "Sandbox Only",
		HandsLoadoutAll = "All Gamemodes",
		HandsAllowPush = "Allow Player Push (Shift + LMB)",
		HandsAllowPushDesc = "Allow shoving other players in passive Hands mode.",
		HandsAllowCombat = "Allow Fist Combat Damage",
		HandsAllowCombatDesc = "Allow combat-mode punches to deal damage with IC2 Hands.",
		HandsDoorKick = "Allow Door Punch Open",
		HandsDoorKickDesc = "Allow punching unlocked rotating doors open in combat mode.",
		MuzzleAimSv = "Muzzle-Aim & Bullet Redirect",
		MuzzleAimSvDesc = "Redirect bullets along the real weapon muzzle (0 = Off, 1 = Client choice, 2 = Force on).",
		MuzzleAimOff = "Off (0)",
		MuzzleAimClient = "Client Choice (1)",
		MuzzleAimForce = "Force On (2)",
		MuzzleADSSv = "Keep Muzzle-Aim in ADS",
		MuzzleADSSvDesc = "Keep redirecting bullets to muzzle while aiming down sights.",
		ResetServer = "Reset Server Settings",
		ResetServerConfirm = "Reset all IC2 server ConVars to their default values?",
		ViewGroup = "Camera & Visibility",
		LocalEnable = "Enable Locally",
		LocalEnableDesc = "Toggle Immersive Camera 2 for yourself (console: ic2_toggle).",
		ADSMode = "ADS Camera Mode",
		ADSModeDesc = "Override how ADS behaves locally (use Custom ADS Offset to fix ArcCW side shift).",
		ADSModeDefault = "Follow Server Setting (0)",
		ADSModeKeep = "Keep Immersive / Hip Offset (1)",
		ADSModeOffset = "Immersive with ADS Offset (2)",
		Realism = "Head Orientation Delta",
		RealismDesc = "Blend filtered head bone tilt over your aim. Disable to lock the horizon flat.",
		HideHead = "Hide Player Head",
		HideHeadDesc = "Hides the head subtree in first-person only (keeps shadows). Disable for JMod helmets.",
		HideVM = "Hide Weapon Viewmodel",
		HideVMDesc = "Hides duplicate 1st-person viewmodel (auto-pauses for VManip).",
		DrawDot = "Draw Aiming Dot",
		DrawDotDesc = "Draw a distance-smoothed world-aligned aiming dot.",
		DotSize = "Dot Size",
		DotSizeDesc = "Size of the aiming dot in pixels.",
		DotStyle = "Dot Color",
		DotWhite = "White",
		DotGreen = "Green",
		DotAmber = "Amber",
		DotCyan = "Cyan",
		DotRed = "Red",
		MuzzleAim = "Muzzle-Aim & Bullet Redirect",
		MuzzleAimDesc = "Aim dot and fire bullets from the real weapon barrel (when server mode = 1).",
		Crosshair3D = "3D2D Surface Crosshair",
		Crosshair3DDesc = "Draw a surface-aligned crosshair on the wall/target hit by the muzzle ray.",
		PitchLimit = "Limit Look Pitch (+-75 deg)",
		PitchLimitDesc = "Dobrograd-style limit that prevents staring vertically into the collar or your back.",
		RealismGroup = "Motion & Dynamics",
		Intensity = "Master Motion Intensity",
		IntensityDesc = "Scales all procedural camera motion effects (0 = off, 1 = normal).",
		LandingDip = "Landing Impact Shock",
		LandingDipDesc = "Smooth shock absorption dip when landing on the ground.",
		RollLean = "Dynamic Lean & Roll",
		RollLeanDesc = "Camera rolls into turns and strafes.",
		Breathing = "Breathing Sway",
		BreathingDesc = "Subtle chest breathing motion (stronger while standing still).",
		GForce = "Neck Inertia (G-Force)",
		GForceDesc = "Camera pitches subtly under acceleration and braking.",
		FootstepBob = "Footstep Bob",
		FootstepBobDesc = "Step motion synchronized with ground movement speed.",
		SpeedFOV = "Dynamic Sprint/Fall FOV",
		SpeedFOVDesc = "Subtle FOV expansion during high-speed movement or falling.",
		Flinch = "Directional Damage Flinch",
		FlinchDesc = "Camera recoils away from incoming damage direction.",
		Saccades = "Micro Eye Saccades (standing jitter)",
		SaccadesDesc = "Tiny idle gaze shifts while standing nearly still.",
		Heartbeat = "Critical Health Pulse",
		HeartbeatDesc = "Crimson vignette and heartbeat pulse at 25 HP or lower.",
		WindRush = "Velocity Wind Rush",
		WindRushDesc = "Dynamic wind rushing audio at high speeds or falling.",
		TuningGroup = "Tuning & Offsets",
		Smooth = "Head Tracking Response (1-20)",
		SmoothDesc = "Controls head-bone & eye inertia only (1 = heavy, 20 = crisp; not mouse look).",
		Transition = "Transition Speed (1-15)",
		TransitionDesc = "How fast camera blends in/out and follows ADS.",
		FovScale = "FOV Scale",
		FovScaleDesc = "Multiplier applied to camera FOV (0.70 - 1.40, 1.0 = default).",
		ZNear = "Near Clip (ZNear, 1.0-3.5)",
		ZNearDesc = "Auto-clamped near walls. Raise to clip collar; lower for close hands.",
		OffsetX = "Offset X (Forward, 0-8)",
		OffsetXDesc = "Pushes camera forward from eyes (body clearance floor enforced).",
		OffsetY = "Offset Y (Left/Right)",
		OffsetYDesc = "Moves the camera left or right.",
		OffsetZ = "Offset Z (Up/Down, -1 to 6)",
		OffsetZDesc = "Moves camera vertically above the collar floor.",
		ADSOffsetX = "ADS Offset X (Mode 2 only)",
		ADSOffsetY = "ADS Offset Y (Mode 2 only)",
		ADSOffsetZ = "ADS Offset Z (Mode 2 only)",
		ADSOffsetDesc = "Applied along the aimed camera axis in Mode 2 only (body clearance relaxes in ADS).",
		Reset = "Reset Client Settings",
		ResetConfirm = "Reset all IC2 client settings to default values?",
		Yes = "Yes",
		Cancel = "Cancel",
	},
	ru = {
		Cat = "Иммерсивность",
		Name = "Настройки камеры",
		Header = "Immersive Camera 2",
		PresetGroup = "Быстрые пресеты",
		PresetComfort = "Комфорт (без укачивания)",
		PresetTactical = "Тактика (баланс)",
		PresetBodycam = "Бодикам (все эффекты)",
		BlacklistGroup = "Чёрный список оружия",
		BlacklistNone = "Оружие не выбрано.",
		BlacklistAdd = "В чёрный список: ",
		BlacklistRemove = "Убрать из чёрного списка: ",
		ServerGroup = "Серверные настройки",
		ServerHint = "Для изменения нужны одиночная игра, хост, SuperAdmin или CAMI IC2_Config.",
		Global = "Включить глобально",
		GlobalDesc = "Включает или выключает Immersive Camera 2 для всех игроков.",
		ADS = "Отключать в прицеле (ADS)",
		ADSDesc = "Возвращает обычную камеру в прицеле (ARC9, TacRP, ArcCW, TFA, CW2, MW, FAS2, арбалет).",
		HandsOnly = "Только с руками / кулаками",
		HandsOnlyDesc = "Включает камеру только когда в руках кулаки, руки, ключи или оружие без модели.",
		HandsMaxMass = "Макс. масса пропа для рук (кг)",
		HandsMaxMassDesc = "Максимальная масса пропа для IC2 Hands (для рэгдоллов предел 1.6x).",
		HandsLoadout = "Выдавать IC2 Hands при спавне",
		HandsLoadoutDesc = "Автоматически выдаёт игрокам оружие Hands при спавне.",
		HandsLoadoutOff = "Выкл",
		HandsLoadoutSandbox = "Только Sandbox",
		HandsLoadoutAll = "Все режимы",
		HandsAllowPush = "Толчок игроков (Shift + ЛКМ)",
		HandsAllowPushDesc = "Разрешает отталкивать других игроков в пассивном режиме рук.",
		HandsAllowCombat = "Урон в боевом режиме рук",
		HandsAllowCombatDesc = "Разрешает ударам кулаками в боевом режиме наносить урон.",
		HandsDoorKick = "Открывать двери ударом",
		HandsDoorKickDesc = "Разрешает открывать незапертые поворотные двери ударом в боевом режиме.",
		MuzzleAimSv = "Стрельба по стволу (Muzzle-Aim)",
		MuzzleAimSvDesc = "Перенаправляет пули по реальному дулу оружия (0 = Выкл, 1 = Выбор игрока, 2 = Всегда).",
		MuzzleAimOff = "Выкл (0)",
		MuzzleAimClient = "Выбор игрока (1)",
		MuzzleAimForce = "Принудительно (2)",
		MuzzleADSSv = "Оставлять Muzzle-Aim в ADS",
		MuzzleADSSvDesc = "Сохраняет перенаправление пуль по дулу во время прицеливания.",
		ResetServer = "Сбросить серверные настройки",
		ResetServerConfirm = "Сбросить все серверные ConVar IC2 к значениям по умолчанию?",
		ViewGroup = "Камера и видимость",
		LocalEnable = "Включить локально",
		LocalEnableDesc = "Локальный выключатель Immersive Camera 2 (консоль: ic2_toggle).",
		ADSMode = "Режим камеры в прицеле (ADS)",
		ADSModeDesc = "Локальное поведение в ADS (отдельный офсет помогает с ArcCW).",
		ADSModeDefault = "По настройке сервера (0)",
		ADSModeKeep = "Оставлять камеру / бедро (1)",
		ADSModeOffset = "Отдельный ADS-офсет (2)",
		Realism = "Наклон от кости головы",
		RealismDesc = "Накладывает сглаженный наклон головы. Выключите для строгого горизонта.",
		HideHead = "Скрывать голову игрока",
		HideHeadDesc = "Скрывает поддерево головы от 1-го лица (тени сохраняются). Отключите для JMod.",
		HideVM = "Скрывать Viewmodel оружия",
		HideVMDesc = "Скрывает дублирующийся Viewmodel (автоматически уступает VManip).",
		DrawDot = "Показывать точку прицела",
		DrawDotDesc = "Рисует сглаженную по дистанции мировую точку прицеливания.",
		DotSize = "Размер точки",
		DotSizeDesc = "Размер точки прицела в пикселях.",
		DotStyle = "Цвет точки",
		DotWhite = "Белый",
		DotGreen = "Зелёный",
		DotAmber = "Янтарный",
		DotCyan = "Голубой",
		DotRed = "Красный",
		MuzzleAim = "Стрельба и прицел по стволу (Muzzle-Aim)",
		MuzzleAimDesc = "Точка и пули идут из реального дула (когда серверный режим = 1).",
		Crosshair3D = "3D2D прицел на поверхности",
		Crosshair3DDesc = "Рисует прицел, прижатый к поверхности в точке попадания луча из ствола.",
		PitchLimit = "Ограничение наклона (+-75 град)",
		PitchLimitDesc = "Как в Dobrograd: не дает смотреть строго вертикально в дыру воротника или на спину.",
		RealismGroup = "Движение и динамика",
		Intensity = "Общая интенсивность эффектов",
		IntensityDesc = "Масштаб всех процедурных эффектов камеры (0 = выкл, 1 = норма).",
		LandingDip = "Амортизация при приземлении",
		LandingDipDesc = "Плавное проседание камеры при приземлении.",
		RollLean = "Крен при поворотах и стрейфе",
		RollLeanDesc = "Наклон камеры при поворотах и боковом движении.",
		Breathing = "Покачивание от дыхания",
		BreathingDesc = "Лёгкое дыхание камеры (сильнее в неподвижном состоянии).",
		GForce = "Инерция шеи (перегрузки)",
		GForceDesc = "Отклонение камеры при ускорении и торможении.",
		FootstepBob = "Покачивание при шаге",
		FootstepBobDesc = "Ритмичное смещение камеры в такт скорости движения.",
		SpeedFOV = "Динамический FOV скорости",
		SpeedFOVDesc = "Расширение поля зрения при быстром движении и падении.",
		Flinch = "Отдача камеры от урона",
		FlinchDesc = "Отклонение камеры в сторону от источника урона.",
		Saccades = "Микросаккады (дрожь стоя)",
		SaccadesDesc = "Мелкие смещения взгляда, когда стоишь почти на месте.",
		Heartbeat = "Пульсация при низком HP",
		HeartbeatDesc = "Виньетка и стук сердца при здоровье 25 HP и ниже.",
		WindRush = "Шум ветра на скорости",
		WindRushDesc = "Нарастающий шум ветра при падении и высокой скорости.",
		TuningGroup = "Калибровка и смещения",
		Smooth = "Отклик головы (1-20)",
		SmoothDesc = "Только для инерции кости головы и глаз (1 = тяжелее, 20 = резко; не мышь).",
		Transition = "Скорость перехода (1-15)",
		TransitionDesc = "Скорость входа/выхода камеры и перехода в ADS.",
		FovScale = "Масштаб FOV",
		FovScaleDesc = "Множитель поля зрения (0.70 - 1.40, 1.0 = стандарт).",
		ZNear = "Ближняя плоскость (1.0-3.5)",
		ZNearDesc = "У стен зажимается автоматически. Выше = меньше ткани; ниже = ближе руки.",
		OffsetX = "Смещение X (Вперёд, 0-8)",
		OffsetXDesc = "Двигает камеру вперёд от глаз (защита от тела всегда активна).",
		OffsetY = "Смещение Y (Влево/Вправо)",
		OffsetYDesc = "Двигает камеру влево или вправо.",
		OffsetZ = "Смещение Z (Вверх/Вниз, -1..6)",
		OffsetZDesc = "Двигает камеру по высоте выше границы воротника.",
		ADSOffsetX = "ADS смещение X (режим 2)",
		ADSOffsetY = "ADS смещение Y (режим 2)",
		ADSOffsetZ = "ADS смещение Z (режим 2)",
		ADSOffsetDesc = "Работает по осям прицела только в режиме 2 (ограничения тела ослабляются в ADS).",
		Reset = "Сбросить клиентские настройки",
		ResetConfirm = "Сбросить все клиентские настройки IC2 к значениям по умолчанию?",
		Yes = "Да",
		Cancel = "Отмена",
	},
}

local cachedLocale = nil
local cachedLangStr = nil
local nextLangCheck = 0
local langCvar = GetConVar("gmod_language")

local function getLocale()
	local now = RealTime()
	if cachedLocale and now < nextLangCheck then
		return cachedLocale
	end
	nextLangCheck = now + 2.0
	if not langCvar then
		langCvar = GetConVar("gmod_language")
	end
	local curLang = langCvar and langCvar:GetString() or "en"
	if curLang ~= cachedLangStr then
		cachedLangStr = curLang
		cachedLocale = curLang == "ru" and LOCALES.ru or LOCALES.en
	end

	return cachedLocale
end

local function refreshCamiAccess()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	if I.IsBasicAdmin(ply) then
		camiHasAccess = true
		return
	end
	if not CAMI or not isfunction(CAMI.PlayerHasAccess) then
		camiHasAccess = false
		return
	end

	local now = RealTime()
	if now < nextCamiCheck then return end
	nextCamiCheck = now + 2.0
	CAMI.PlayerHasAccess(ply, "IC2_Config", function(hasAccess)
		camiHasAccess = hasAccess == true
	end)
end

local function canEditServerSettings()
	local ply = LocalPlayer()
	if isAdminForConfig(ply) then return true end
	refreshCamiAccess()

	return camiHasAccess
end

local function setSliderEnabled(slider, enabled)
	slider:SetEnabled(enabled)
	if IsValid(slider.Slider) then slider.Slider:SetEnabled(enabled) end
	if IsValid(slider.TextArea) then
		slider.TextArea:SetEnabled(enabled)
		slider.TextArea:SetEditable(enabled)
	end
	if IsValid(slider.Scratch) then slider.Scratch:SetEnabled(enabled) end
end

local function setControlEnabled(entry, canEdit)
	local ctrl = entry.control
	if not IsValid(ctrl) then return end

	if entry.kind == "bool" then
		ctrl:SetEnabled(canEdit)
		if IsValid(ctrl.Button) then ctrl.Button:SetEnabled(canEdit) end
	elseif entry.kind == "float" then
		setSliderEnabled(ctrl, canEdit)
	elseif entry.kind == "int_combo" then
		ctrl:SetEnabled(canEdit)
		if not canEdit and ctrl:IsMenuOpen() then ctrl:CloseMenu() end
	end
end

local function clearStateTimers(state, flushPending)
	if not state or not state.timers then return end

	local allowFlush = flushPending and not shuttingDown and canEditServerSettings()
	for timerName, pending in pairs(state.timers) do
		if timer.Exists(timerName) then
			if allowFlush and pending then
				I.SendServerConVar(pending.name, pending.value)
			end
			timer.Remove(timerName)
		end
	end
	state.timers = {}
end

local function invalidateScrollParent(panel)
	if not IsValid(panel) then return end
	panel:InvalidateLayout(true)
	local p = panel:GetParent()
	if IsValid(p) then p:InvalidateLayout(true) end
end

local function addSection(panel, title, expanded)
	local cat = vgui.Create("DCollapsibleCategory", panel)
	cat:SetLabel(title)
	cat:SetExpanded(expanded ~= false)

	local body = vgui.Create("DForm", cat)
	body:SetName("")
	body:DockPadding(0, 0, 0, 8)
	if IsValid(body.Header) then
		body.Header:SetTall(0)
		body.Header:SetVisible(false)
		body.Header:SetMouseInputEnabled(false)
	end
	body.Paint = function() end
	cat:SetContents(body)

	cat.OnToggle = function()
		invalidateScrollParent(panel)
	end

	panel:AddItem(cat)

	return body
end

local function addClientSlider(form, label, cvarName, minVal, maxVal, decimals, defaultVal)
	local slider = form:NumSlider(label, cvarName, minVal, maxVal, decimals)
	if IsValid(slider) and defaultVal ~= nil then
		slider:SetDefaultValue(defaultVal)
	end

	return slider
end

local function addClientCombo(form, label, cvarName, choices, minVal, maxVal, state)
	local wrap = vgui.Create("DPanel")
	wrap:SetPaintBackground(false)

	local lbl = vgui.Create("DLabel", wrap)
	lbl:SetText(label)
	lbl:SetDark(true)
	lbl:SetWrap(true)
	lbl:SetAutoStretchVertical(true)
	lbl:Dock(TOP)

	local combo = vgui.Create("DComboBox", wrap)
	combo:Dock(TOP)
	combo:DockMargin(0, 2, 0, 0)
	combo:SetTall(22)
	combo:SetSortItems(false)

	local dataToIdx = {}
	for idx = 1, #choices do
		combo:AddChoice(choices[idx].label, choices[idx].value)
		dataToIdx[choices[idx].value] = idx
	end

	local cvar = GetConVar(cvarName)
	local cur = cvar and math.Clamp(cvar:GetInt(), minVal, maxVal) or minVal
	combo:ChooseOptionID(dataToIdx[cur] or 1)

	combo.OnSelect = function(_, _, _, data)
		if state.suppressClient or not cvar then return end
		cvar:SetInt(math.Clamp(tonumber(data) or minVal, minVal, maxVal))
	end

	wrap.PerformLayout = function(self)
		local w = self:GetWide()
		if w > 0 then lbl:SetWide(w) end
		lbl:SizeToContentsY()
		local wantH = math.max(42, lbl:GetTall() + 26)
		if self:GetTall() ~= wantH then
			self:SetTall(wantH)
			self:InvalidateParent()
		end
	end

	wrap:SetTall(48)
	form:AddItem(wrap)

	state.clientCombos[#state.clientCombos + 1] = {
		control = combo,
		cvar = cvar,
		minVal = minVal,
		maxVal = maxVal,
		dataToIdx = dataToIdx,
	}

	return combo
end

local function addServerCheckBox(form, label, spec, state)
	local cb = vgui.Create("DCheckBoxLabel")
	cb:SetText(label)
	cb:SetDark(true)
	cb:SetChecked(spec.cvar:GetBool())
	cb:SizeToContents()

	local entry = {
		kind = "bool",
		control = cb,
		spec = spec,
		ignoreSyncUntil = 0,
	}
	setControlEnabled(entry, state.canEdit)

	cb.OnChange = function(_, val)
		if state.suppressNet or not state.canEdit then return end
		entry.ignoreSyncUntil = RealTime() + EDIT_SYNC_GRACE
		I.SendServerConVar(spec.name, val)
	end

	form:AddItem(cb)
	state.controls[#state.controls + 1] = entry
end

local function addServerNumSlider(form, label, spec, decimals, state)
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

	local timerName = "IC2_MenuDebounce_" .. state.id .. "_" .. spec.name
	local entry = {
		kind = "float",
		control = slider,
		spec = spec,
		decimals = decimals,
		timerName = timerName,
		ignoreSyncUntil = 0,
	}
	setControlEnabled(entry, state.canEdit)
	slider:SizeToContents()

	slider.OnValueChanged = function(_, rawVal)
		if state.suppressNet or not state.canEdit then return end
		local isTyping = IsValid(slider.TextArea) and slider.TextArea == vgui.GetKeyboardFocus()
		if isTyping then
			local txt = slider.TextArea:GetText()
			local parsed = tonumber(txt)
			if txt == "" or not parsed or parsed < minVal or parsed > maxVal then
				return
			end
		end
		local rounded = math.Clamp(math.Round(rawVal, decimals), minVal, maxVal)
		entry.ignoreSyncUntil = RealTime() + EDIT_SYNC_GRACE
		state.timers[timerName] = {name = spec.name, value = rounded}
		timer.Create(timerName, isTyping and 0.45 or SLIDER_DEBOUNCE_DELAY, 1, function()
			state.timers[timerName] = nil
			if shuttingDown or not canEditServerSettings() then return end
			entry.ignoreSyncUntil = RealTime() + EDIT_SYNC_GRACE
			I.SendServerConVar(spec.name, rounded)
		end)
	end

	form:AddItem(slider)
	state.controls[#state.controls + 1] = entry
end

local function addServerComboBox(form, label, spec, choices, state)
	local wrap = vgui.Create("DPanel")
	wrap:SetPaintBackground(false)

	local lbl = vgui.Create("DLabel", wrap)
	lbl:SetText(label)
	lbl:SetDark(true)
	lbl:SetWrap(true)
	lbl:SetAutoStretchVertical(true)
	lbl:Dock(TOP)

	local combo = vgui.Create("DComboBox", wrap)
	combo:Dock(TOP)
	combo:DockMargin(0, 2, 0, 0)
	combo:SetTall(22)
	combo:SetSortItems(false)

	local dataToIndex = {}
	for idx = 1, #choices do
		combo:AddChoice(choices[idx].label, choices[idx].value)
		dataToIndex[choices[idx].value] = idx
	end

	local initial = math.Clamp(spec.cvar:GetInt(), spec.min or 0, spec.max or 2)
	state.suppressNet = true
	combo:ChooseOptionID(dataToIndex[initial] or 1)
	state.suppressNet = false

	local entry = {
		kind = "int_combo",
		control = combo,
		spec = spec,
		dataToIndex = dataToIndex,
		ignoreSyncUntil = 0,
	}
	setControlEnabled(entry, state.canEdit)

	combo.OnSelect = function(_, _, _, data)
		if state.suppressNet or not state.canEdit then return end
		local val = math.Clamp(tonumber(data) or (spec.min or 0), spec.min or 0, spec.max or 2)
		entry.ignoreSyncUntil = RealTime() + EDIT_SYNC_GRACE
		I.SendServerConVar(spec.name, val)
	end

	wrap.PerformLayout = function(self)
		local w = self:GetWide()
		if w > 0 then lbl:SetWide(w) end
		lbl:SizeToContentsY()
		local wantH = math.max(42, lbl:GetTall() + 26)
		if self:GetTall() ~= wantH then
			self:SetTall(wantH)
			self:InvalidateParent()
		end
	end

	wrap:SetTall(48)
	form:AddItem(wrap)
	state.controls[#state.controls + 1] = entry
end

local function syncSingleControl(entry, state, now, permChanged)
	local ctrl = entry.control
	local spec = entry.spec
	if not IsValid(ctrl) or not spec or not spec.cvar then return end

	if permChanged then
		setControlEnabled(entry, state.canEdit)
	end
	if now < entry.ignoreSyncUntil then return end

	if entry.kind == "bool" then
		local live = spec.cvar:GetBool()
		if ctrl:GetChecked() ~= live then
			state.suppressNet = true
			ctrl:SetChecked(live)
			state.suppressNet = false
		end
	elseif entry.kind == "float" and not ctrl:IsEditing() and not timer.Exists(entry.timerName) then
		local minVal = spec.min or 10
		local maxVal = spec.max or 500
		local live = math.Clamp(math.Round(spec.cvar:GetFloat(), entry.decimals), minVal, maxVal)
		if math.abs(math.Round(ctrl:GetValue(), entry.decimals) - live) > 0.001 then
			state.suppressNet = true
			ctrl:SetValue(live)
			state.suppressNet = false
		end
	elseif entry.kind == "int_combo" and not ctrl:IsMenuOpen() then
		local live = math.Clamp(spec.cvar:GetInt(), spec.min or 0, spec.max or 2)
		local targetId = entry.dataToIndex[live] or 1
		if ctrl:GetSelectedID() ~= targetId then
			state.suppressNet = true
			ctrl:ChooseOptionID(targetId)
			state.suppressNet = false
		end
	end
end

local function syncServerControls(state)
	local now = RealTime()
	local canEdit = canEditServerSettings()
	local permChanged = canEdit ~= state.canEdit
	state.canEdit = canEdit

	if permChanged then
		if IsValid(state.hintLabel) then
			state.hintLabel:SetVisible(not canEdit)
		end
		if IsValid(state.resetServerBtn) then
			state.resetServerBtn:SetEnabled(canEdit)
		end
	end

	for i = 1, #state.controls do
		syncSingleControl(state.controls[i], state, now, permChanged)
	end

	for i = 1, #state.clientCombos do
		local item = state.clientCombos[i]
		if IsValid(item.control) and item.cvar and not item.control:IsMenuOpen() then
			local live = math.Clamp(item.cvar:GetInt(), item.minVal, item.maxVal)
			local targetId = item.dataToIdx[live] or 1
			if item.control:GetSelectedID() ~= targetId then
				state.suppressClient = true
				item.control:ChooseOptionID(targetId)
				state.suppressClient = false
			end
		end
	end
end

local function updateBlacklistButton(btn, L)
	if not IsValid(btn) then return end

	local ply = LocalPlayer()
	local wep = IsValid(ply) and ply:GetActiveWeapon()
	if not IsValid(wep) then
		btn:SetText(L.BlacklistNone)
		btn:SetEnabled(false)
		btn._ic2Class = nil
		return
	end

	local class = wep:GetClass()
	if not isstring(class) or class == "" then
		btn:SetText(L.BlacklistNone)
		btn:SetEnabled(false)
		btn._ic2Class = nil
		return
	end
	if I.IsWeaponHardBlacklisted and I.IsWeaponHardBlacklisted(wep) then
		btn:SetText(L.BlacklistRemove .. class .. " (built-in)")
		btn:SetEnabled(false)
		btn._ic2Class = nil
		return
	end
	btn._ic2Class = class
	btn:SetEnabled(true)
	if I.IsWeaponUserBlacklisted(class) then
		btn:SetText(L.BlacklistRemove .. class)
	else
		btn:SetText(L.BlacklistAdd .. class)
	end
end

local function populateIC2Panel(panel)
	if panel._IC2_State then
		clearStateTimers(panel._IC2_State, true)
	end

	if panel.ClearControls then
		panel:ClearControls()
	else
		panel:Clear()
	end

	local L = getLocale()
	local sv = I.SV_CVARS
	local b = I.BOUNDS
	local d = I.CL_DEFAULTS

	nextStateId = nextStateId + 1
	local state = {
		id = nextStateId,
		canEdit = canEditServerSettings(),
		suppressNet = false,
		suppressClient = false,
		nextSync = 0,
		controls = {},
		clientCombos = {},
		timers = {},
		hintLabel = nil,
		resetServerBtn = nil,
		blacklistBtn = nil,
	}
	panel._IC2_State = state

	local title = vgui.Create("DLabel")
	title:SetText(L.Header)
	title:SetFont("DermaLarge")
	title:SetDark(true)
	title:SizeToContents()
	panel:AddItem(title)

	local presetForm = addSection(panel, L.PresetGroup)
	for _, info in ipairs({
		{label = L.PresetComfort, key = "comfort"},
		{label = L.PresetTactical, key = "tactical"},
		{label = L.PresetBodycam, key = "bodycam"},
	}) do
		local btn = vgui.Create("DButton")
		btn:SetText(info.label)
		btn:SetTall(24)
		btn.DoClick = function()
			I.ApplyClientPreset(info.key)
		end
		presetForm:AddItem(btn)
	end

	local viewForm = addSection(panel, L.ViewGroup)
	viewForm:CheckBox(L.LocalEnable, "cl_immersive_cam_enable")
	viewForm:ControlHelp(L.LocalEnableDesc)

	addClientCombo(viewForm, L.ADSMode, "cl_immersive_cam_ads_mode", {
		{label = L.ADSModeDefault, value = 0},
		{label = L.ADSModeKeep, value = 1},
		{label = L.ADSModeOffset, value = 2},
	}, b.ads_mode_min, b.ads_mode_max, state)
	viewForm:ControlHelp(L.ADSModeDesc)

	viewForm:CheckBox(L.Realism, "cl_immersive_cam_realism")
	viewForm:ControlHelp(L.RealismDesc)

	viewForm:CheckBox(L.HideHead, "cl_immersive_cam_hide_head")
	viewForm:ControlHelp(L.HideHeadDesc)

	viewForm:CheckBox(L.HideVM, "cl_immersive_cam_hide_viewmodel")
	viewForm:ControlHelp(L.HideVMDesc)

	viewForm:CheckBox(L.DrawDot, "cl_immersive_cam_draw_dot")
	viewForm:ControlHelp(L.DrawDotDesc)

	addClientSlider(viewForm, L.DotSize, "cl_immersive_cam_dot_size", b.dot_size_min, b.dot_size_max, 0,
		tonumber(d.cl_immersive_cam_dot_size))
	addClientCombo(viewForm, L.DotStyle, "cl_immersive_cam_dot_style", {
		{label = L.DotWhite, value = 0},
		{label = L.DotGreen, value = 1},
		{label = L.DotAmber, value = 2},
		{label = L.DotCyan, value = 3},
		{label = L.DotRed, value = 4},
	}, b.dot_style_min, b.dot_style_max, state)

	viewForm:CheckBox(L.MuzzleAim, "cl_immersive_cam_muzzle_aim")
	viewForm:ControlHelp(L.MuzzleAimDesc)

	viewForm:CheckBox(L.Crosshair3D, "cl_immersive_cam_crosshair_3d")
	viewForm:ControlHelp(L.Crosshair3DDesc)

	viewForm:CheckBox(L.PitchLimit, "cl_immersive_cam_pitch_limit")
	viewForm:ControlHelp(L.PitchLimitDesc)

	local blForm = addSection(panel, L.BlacklistGroup)
	local blBtn = vgui.Create("DButton")
	blBtn:SetTall(26)
	blBtn.DoClick = function(self)
		if self._ic2Class then
			I.ToggleWeaponBlacklist(self._ic2Class)
			updateBlacklistButton(self, L)
		end
	end
	blForm:AddItem(blBtn)
	state.blacklistBtn = blBtn
	updateBlacklistButton(blBtn, L)

	local motionForm = addSection(panel, L.RealismGroup)
	addClientSlider(motionForm, L.Intensity, "cl_immersive_cam_intensity", b.intensity_min, b.intensity_max, 2,
		tonumber(d.cl_immersive_cam_intensity))
	motionForm:ControlHelp(L.IntensityDesc)

	motionForm:CheckBox(L.LandingDip, "cl_immersive_cam_landing_dip")
	motionForm:ControlHelp(L.LandingDipDesc)

	motionForm:CheckBox(L.RollLean, "cl_immersive_cam_roll_lean")
	motionForm:ControlHelp(L.RollLeanDesc)

	motionForm:CheckBox(L.Breathing, "cl_immersive_cam_breathing")
	motionForm:ControlHelp(L.BreathingDesc)

	motionForm:CheckBox(L.GForce, "cl_immersive_cam_gforce")
	motionForm:ControlHelp(L.GForceDesc)

	motionForm:CheckBox(L.FootstepBob, "cl_immersive_cam_footstep_bob")
	motionForm:ControlHelp(L.FootstepBobDesc)

	motionForm:CheckBox(L.SpeedFOV, "cl_immersive_cam_speed_fov")
	motionForm:ControlHelp(L.SpeedFOVDesc)

	motionForm:CheckBox(L.Flinch, "cl_immersive_cam_flinch")
	motionForm:ControlHelp(L.FlinchDesc)

	motionForm:CheckBox(L.Saccades, "cl_immersive_cam_saccades")
	motionForm:ControlHelp(L.SaccadesDesc)

	motionForm:CheckBox(L.Heartbeat, "cl_immersive_cam_heartbeat")
	motionForm:ControlHelp(L.HeartbeatDesc)

	motionForm:CheckBox(L.WindRush, "cl_immersive_cam_wind_rush")
	motionForm:ControlHelp(L.WindRushDesc)

	local tuneForm = addSection(panel, L.TuningGroup, false)
	addClientSlider(tuneForm, L.Smooth, "cl_immersive_cam_smooth", b.smooth_min, b.smooth_max, 0,
		tonumber(d.cl_immersive_cam_smooth))
	tuneForm:ControlHelp(L.SmoothDesc)

	addClientSlider(tuneForm, L.Transition, "cl_immersive_cam_transition", b.transition_min, b.transition_max, 1,
		tonumber(d.cl_immersive_cam_transition))
	tuneForm:ControlHelp(L.TransitionDesc)

	addClientSlider(tuneForm, L.FovScale, "cl_immersive_cam_fov_scale", b.fov_scale_min, b.fov_scale_max, 2,
		tonumber(d.cl_immersive_cam_fov_scale))
	tuneForm:ControlHelp(L.FovScaleDesc)

	addClientSlider(tuneForm, L.ZNear, "cl_immersive_cam_znear", b.znear_min, b.znear_max, 2,
		tonumber(d.cl_immersive_cam_znear))
	tuneForm:ControlHelp(L.ZNearDesc)

	addClientSlider(tuneForm, L.OffsetX, "cl_immersive_cam_offset_x", b.offset_x_min, b.offset_x_max, 1,
		tonumber(d.cl_immersive_cam_offset_x))
	tuneForm:ControlHelp(L.OffsetXDesc)

	addClientSlider(tuneForm, L.OffsetY, "cl_immersive_cam_offset_y", b.offset_min, b.offset_max, 1,
		tonumber(d.cl_immersive_cam_offset_y))
	tuneForm:ControlHelp(L.OffsetYDesc)

	addClientSlider(tuneForm, L.OffsetZ, "cl_immersive_cam_offset_z", b.offset_z_min, b.offset_z_max, 1,
		tonumber(d.cl_immersive_cam_offset_z))
	tuneForm:ControlHelp(L.OffsetZDesc)

	local adsOffsetSliders = {
		addClientSlider(tuneForm, L.ADSOffsetX, "cl_immersive_cam_ads_offset_x", b.ads_offset_min, b.ads_offset_max, 1,
			tonumber(d.cl_immersive_cam_ads_offset_x)),
		addClientSlider(tuneForm, L.ADSOffsetY, "cl_immersive_cam_ads_offset_y", b.ads_offset_min, b.ads_offset_max, 1,
			tonumber(d.cl_immersive_cam_ads_offset_y)),
		addClientSlider(tuneForm, L.ADSOffsetZ, "cl_immersive_cam_ads_offset_z", b.ads_offset_min, b.ads_offset_max, 1,
			tonumber(d.cl_immersive_cam_ads_offset_z)),
	}
	tuneForm:ControlHelp(L.ADSOffsetDesc)
	local adsModeCvar = GetConVar("cl_immersive_cam_ads_mode")
	local function updateADSOffsetEnabled()
		local enabled = adsModeCvar and adsModeCvar:GetInt() == 2 or false
		for i = 1, #adsOffsetSliders do
			if IsValid(adsOffsetSliders[i]) then
				setSliderEnabled(adsOffsetSliders[i], enabled)
			end
		end
	end
	updateADSOffsetEnabled()
	local oldThink = tuneForm.Think
	local lastADSMode = adsModeCvar and adsModeCvar:GetInt() or 0
	tuneForm.Think = function(self)
		if oldThink then oldThink(self) end
		if adsModeCvar then
			local curMode = adsModeCvar:GetInt()
			if curMode ~= lastADSMode then
				lastADSMode = curMode
				updateADSOffsetEnabled()
			end
		end
	end

	local serverForm = addSection(panel, L.ServerGroup, false)
	addServerCheckBox(serverForm, L.Global, sv.enable, state)
	serverForm:ControlHelp(L.GlobalDesc)

	addServerCheckBox(serverForm, L.ADS, sv.ads, state)
	serverForm:ControlHelp(L.ADSDesc)

	addServerCheckBox(serverForm, L.HandsOnly, sv.hands_only, state)
	serverForm:ControlHelp(L.HandsOnlyDesc)

	addServerNumSlider(serverForm, L.HandsMaxMass, sv.hands_max_mass, 0, state)
	serverForm:ControlHelp(L.HandsMaxMassDesc)

	addServerComboBox(serverForm, L.HandsLoadout, sv.hands_loadout, {
		{label = L.HandsLoadoutOff, value = 0},
		{label = L.HandsLoadoutSandbox, value = 1},
		{label = L.HandsLoadoutAll, value = 2},
	}, state)
	serverForm:ControlHelp(L.HandsLoadoutDesc)

	addServerCheckBox(serverForm, L.HandsAllowPush, sv.hands_allow_push, state)
	serverForm:ControlHelp(L.HandsAllowPushDesc)

	addServerCheckBox(serverForm, L.HandsAllowCombat, sv.hands_allow_combat, state)
	serverForm:ControlHelp(L.HandsAllowCombatDesc)

	addServerCheckBox(serverForm, L.HandsDoorKick, sv.hands_door_kick, state)
	serverForm:ControlHelp(L.HandsDoorKickDesc)

	addServerComboBox(serverForm, L.MuzzleAimSv, sv.muzzle_aim, {
		{label = L.MuzzleAimOff, value = 0},
		{label = L.MuzzleAimClient, value = 1},
		{label = L.MuzzleAimForce, value = 2},
	}, state)
	serverForm:ControlHelp(L.MuzzleAimSvDesc)

	addServerCheckBox(serverForm, L.MuzzleADSSv, sv.muzzle_ads, state)
	serverForm:ControlHelp(L.MuzzleADSSvDesc)

	local resetSvBtn = vgui.Create("DButton")
	resetSvBtn:SetText(L.ResetServer)
	resetSvBtn:SetTall(24)
	resetSvBtn:SetEnabled(state.canEdit)
	resetSvBtn.DoClick = function()
		if not canEditServerSettings() then return end
		Derma_Query(L.ResetServerConfirm, L.Header, L.Yes, function()
			if not canEditServerSettings() then return end
			if IsValid(panel) and panel._IC2_State == state then
				clearStateTimers(state, false)
				local graceUntil = game.SinglePlayer() and 0 or (RealTime() + EDIT_SYNC_GRACE)
				for i = 1, #state.controls do
					state.controls[i].ignoreSyncUntil = graceUntil
				end
			end
			for _, spec in pairs(sv) do
				I.SendServerConVar(spec.name, spec.default)
			end
		end, L.Cancel)
	end
	serverForm:AddItem(resetSvBtn)
	state.resetServerBtn = resetSvBtn

	state.hintLabel = serverForm:ControlHelp(L.ServerHint)
	if IsValid(state.hintLabel) then
		state.hintLabel:SetVisible(not state.canEdit)
	end

	local resetBtn = vgui.Create("DButton")
	resetBtn:SetText(L.Reset)
	resetBtn:SetTall(28)
	resetBtn.DoClick = function()
		Derma_Query(L.ResetConfirm, L.Header, L.Yes, function()
			I.ResetClientConfigBatch()
		end, L.Cancel)
	end
	panel:AddItem(resetBtn)

	local verLabel = vgui.Create("DLabel")
	verLabel:SetText("v" .. IC2.Version)
	verLabel:SetFont("DermaDefault")
	verLabel:SetTextColor(VERSION_COLOR)
	verLabel:SetContentAlignment(6)
	panel:AddItem(verLabel)

	if panel._IC2_HooksInstalled then return end
	panel._IC2_HooksInstalled = true

	local prevThink = panel.Think
	panel.Think = function(self)
		if prevThink then prevThink(self) end
		if not self:IsVisible() then return end

		local curState = self._IC2_State
		if not curState then return end

		local now = RealTime()
		if now < curState.nextSync then return end
		curState.nextSync = now + SYNC_INTERVAL

		syncServerControls(curState)
		updateBlacklistButton(curState.blacklistBtn, getLocale())
	end

	local prevRemove = panel.OnRemove
	panel.OnRemove = function(self)
		clearStateTimers(self._IC2_State, true)
		if prevRemove then prevRemove(self) end
	end
end

hook.Add("AddToolMenuCategories", "IC2_MenuCategory", function()
	spawnmenu.AddToolCategory("Options", "Immersive_Cam", getLocale().Cat)
end)

hook.Add("PopulateToolMenu", "IC2_Menu", function()
	spawnmenu.AddToolMenuOption(
		"Options",
		"Immersive_Cam",
		"IC2_Settings",
		getLocale().Name,
		nil,
		nil,
		populateIC2Panel
	)
end)

concommand.Add("ic2_menu", function()
	if IsValid(activeMenuFrame) then
		activeMenuFrame:MakePopup()
		activeMenuFrame:MoveToFront()
		return
	end

	local L = getLocale()
	local frame = vgui.Create("DFrame")
	frame:SetTitle(L.Header .. " - " .. L.Name)
	frame:SetSize(math.min(460, ScrW() * 0.9), math.min(680, ScrH() * 0.9))
	frame:Center()
	frame:MakePopup()
	frame.OnRemove = function()
		if activeMenuFrame == frame then
			activeMenuFrame = nil
		end
	end
	activeMenuFrame = frame

	local scroll = vgui.Create("DScrollPanel", frame)
	scroll:Dock(FILL)

	-- Use base DForm (ControlPanel only exists in Sandbox)
	local form = vgui.Create("DForm", scroll)
	form:Dock(TOP)
	form:SetName("")
	if IsValid(form.Header) then
		form.Header:SetTall(0)
		form.Header:SetVisible(false)
		form.Header:SetMouseInputEnabled(false)
	end
	populateIC2Panel(form)
end, nil, "Open Immersive Camera 2 settings window")
