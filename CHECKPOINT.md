# CHECKPOINT — состояние на паузу 2026-12-23 ~23:40

Цель пользователя: «все исправляй, хуйню не делай, думай чтоб было логично и реалистично и без багов». Работа остановлена по команде пользователя. Продолжать с этого файла, ничего не переделывать из сделанного и проверенного.

## Репозиторий и GitHub

- Локально: `C:\Program Files (x86)\Steam\steamapps\common\GarrysMod\garrysmod\addons\ic`, ветка master.
- Публично: https://github.com/msmr14/immersive-camera-2 (private=false, default branch master).
- HEAD на момент паузы: `80f674b` запушен, ls-remote совпадал. Этот CHECKPOINT.md после записи закоммитить одним файлом и запушить.
- Авторизация: Windows Git Credential Manager уже залогинен под msmr14, `git push origin master` работает напрямую без gh. gh портативный 2.108.0 лежит в `C:\Users\n300l\Documents\random\tools\gh\bin\gh.exe`, но НЕ авторизован, для пуша не нужен.
- Коммиты по порядку: ee564ed initial, 291b8a6 spawnmenu nil nil red-first, b384e11 gmad tags/ignore + idle camera trace skip, 3d1a8dc IsFirstTimePredicted punches, be4ada7 SetCarrying eligibility + restore timer cap 50, 25b518e best-of FLINCH (cherry-pick A 802bbdc, B 217fa80 проиграл 15+1 против 14+1, worktrees и ветки кандидатов удалены), 07548f3 camera body-hit fallback blend0+drawBody=false+hideVM=false, 4a3f0ae ragdoll mass recompute, 2bbeba7 NW mass sync, ef06fcc punch damage gate + IsValid rechecks, f56f100 ragdoll throw bone mass, 80f674b wake all ragdoll bones.
- В рабочем дереве на паузу: только `M lua/tests/ic2/main.lua` (+16 строк, 19-й кейс сварных масс от остановленной клетки). `ic2_hands.lua` не изменён в этой задаче. Игру закрыть некому: процессов gmod_win64 нет, порт 27080 свободен.

## Клетка вокруг аддона, всё установлено и проверено

- glualint 1.30.0 в PATH (`C:\Users\n300l\.bun\bin\glualint.exe`), `glualint lint` всего lua EXIT=0 многократно.
- LuaLS 3.19.4 в `C:\Users\n300l\Documents\random\tools\lua-language-server\bin\`, релизная библиотека и плагин gmod-luals v0028 в `tools\gmod-luals-release\` (271 файл аннотаций), `.luarc.json` и `.glua-api-snippets.json` в корне ic. A/B доказано: без конфига 8 проблем на сниппетах, с конфигом 0, без плагина и библиотеки 2 undefined-global; nonstandardSymbol и runtime.special работают, lowercase-global disable виден только на Information, inject-field и duplicate-set-field disable на сниппетах не сработали даже без конфига.
- Диагностика LuaLS по ic растёт с числом тест кейсов из-за глобала expect в тестах: последний полный прогон 239 total, из них 105 в `lua/tests/ic2/main.lua` (88 undefined-global). В рантайм файлах остаток в основном undefined-field по динамическим полям, триаж на выборке 124 уникальных дал 0 реальных nil багов.
- Плагин `.opencode/plugins/glua-gate.js` в формате V1, версия OpenCode на машине 1.19.6, сигнатуры совпадают с типом Hooks. Проверки: блок путей в before включая bash и apply_patch, glualint nothrow с доклейкой stdout/stderr в after, gateWarnings (hot alloc, net без AddNetworkString, client libs в sv_, регистрация в cl_), compaction hook. Тест 15/15 ALL-PASS в `C:\Users\n300l\AppData\Local\Temp\opencode\test-glua-gate.mjs`.
- `AGENTS.md` в корне ic урезан до минимальных требований, инварианты дублируются скриптом гейта.
- Мост ExtReMLapin/gmod-mcp v0.3.11 установлен в игру: `garrysmod\lua\bin\gmsv_mcpagent_win64.dll` и `lua\autorun\server\mcpagent_boot.lua`, токен в `%APPDATA%\gmod-mcp\token` (не печатать), запуск игры только с `-mcp`, слушает 127.0.0.1:27080. GLuaTest клонирован в `addons\GLuaTest`, тесты аддона в `lua/tests/ic2/main.lua`.
- Упаковка gmad собирается с EXIT=0 только с 2 тегами, dev файлы `.luarc.json`, `.glua-api-snippets.json`, `.opencode/*` отрезаны ignore и не попадают в пакет.

## GLuaTest состояние

- Запуск: игра с `-mcp -condebug -windowed -w 800 -h 600 -dxlevel 95 +engine_no_focus_sleep 0 +snd_mute_losefocus 0 +map gm_flatgrass`, затем MCP console_exec realm server, cmd `gluatest_run_tests ic2`. Авторан на Tick при загрузке карты тоже есть, серверный enable по умолчанию 1.
- Закрыто зелёным: 18 PASS / 0 FAIL на HEAD 80f674b. Девятнадцатый кейс сварных масс написан, его красный прогон НЕ состоялся (см ниже), зелёного по нему нет.
- Схемы MCP: lua_exec требует code, есть realm; console_exec требует cmd; tests_run требует path; game_quit без аргументов. Ловушка PowerShell: параметр функции НЕ называть `$args`, иначе JSON аргументы уходят пустым массивом, называть `$toolArgs`. Ответы могут быть SSE, парсить строки data:. Правило одного инстанса Source жёсткое: второй запуск при живой игре даёт диалог Only one instance, чужие процессы не убивать, только свои PID.

## Незавершённая задача 1: сварные массы, клетка остановлена на красном запуске

- Что успеть сделано: прочитан IsEligibleForPickup и IsStandingOnEntity, зафиксирована старая проверка `elseif phys:GetMass() > maxMass` около строки 628 в ic2_hands.lua, добавлен 19-й кейс в тесты (+16 строк, незакоммичен), glualint теста EXIT=0.
- Что НЕ сделано: красный прогон не состоялся. Первый PID 20996 завершился рано с кодом -1, второй PID 11856 за 180 секунд не поднял порт и был убит как свой, рядом работали чужие gmod_win64 которые не трогали. ic2_hands.lua не изменён, фикса, зелёного прогона, LuaLS, коммита и пуша по этой задаче нет.
- Продолжить ровно с этого места: 1) git diff lua/tests/ic2/main.lua глянуть формулировку кейса; 2) убедиться что процессов gmod_win64 нет и порт 27080 свободен; 3) красный прогон ожидай PASS 18 FAIL 1; 4) фикс в eligibility: для не рэгдоллов масса = сумма по всем физобъектам сущности плюс на сервере суммы связанных сущностей из constraint.GetAllConstrainedEntities без двойного учёта самой сущности, сравнение с тем же maxMass, клиентский путь без constraint не ломать, рэгдолл ветку не трогать; 5) glualint всего lua EXIT=0, LuaLS одна строка цифр; 6) зелёный PASS 19 FAIL 0; 7) коммит только weapons и тесты "fix: sum welded and multi-physics prop mass in eligibility (red-first)" и пуш с проверкой ls-remote.

## Незавершённая задача 2: остаточный клиппинг камеры, клетка остановлена на разведке

- Пользователь зашёл в обычную игру после фикса 07548f3 и сообщил что баг с его видео всё ещё есть. Прошлый фикс закрыл только ветку Hit при точке внутри радиуса тела.
- Вторая клетка игру НЕ запускала: ждала чужой тестовый инстанс PID 11856, он закрылся сам, правок и коммитов от неё нет. Сценарии и замер smooth не начаты.
- Успетая grep разведка cl_camera.lua: S.camWeight движется в строках 610-617 через math_Approach с dt*rate; CFG.smooth читается на строке 722 в damp(CFG.smooth, dt) для smoothHeadP/Y/R отдельно от camWeight; ветка StartSolid на строке 913 с прежним fallback без отключения тела это главный подозреваемый непокрытый путь; drawBody=false и hideVM=false стоят на 927-928 только в ветке Hit тела; VIEW_DATA.drawviewer = S.drawBody на строке 955; поздние чтения drawBody и hideVM на 962, 1036, 1050 в VM handoff. Номера строк после последних правок могли сдвинуться на единицы, перечитай перед работой.
- Доказанный механизм первого бага: трейс камеры с hull 3.5 проходит мимо своей модели из-за фильтра с игроком, при стене в 10 юнитах HitPos на дистанции 8.2 от глаза внутри объёма головы и шеи, blend 1 ставит origin точно в HitPos, hide_head прячет только поддерево головы. Воспроизведено скриншотами на HL2, ARC9 X16 и M1911 одинаково, физик пушка в блэклисте не клиппит, ADS и MirrorVMWM по первому разбору невиновны, но в живой игре пользователя могли быть другие ветки и дистанции.
- Настройки пользователя фактически из cfg/client.vdf, не из config.cfg где ic2 строк нет: realism 1, hide_head 1, znear 0.5 (кодовый дефолт 2.0 усиливает видимость внутренностей), smooth 1, transition 20, fov_scale 1.15, offsets по 0, все фичи по 1. Кодовые дефолты в cl_config.lua: realism 1, hide_head 1, znear 2.0, smooth 15, transition 4.
- Оружие с кадров пользователя: чёрные перчатки и хват двумя руками, живой X16 дал ту же картинку на месте, HL2 пистолет одной рукой отличается. Классы ARC9 MW19 лежат не папками в addons а workshop контентом, в живом реестре игры 375 стволов, пистолеты arc9_cod2019_pi_x16, m1911, m19, 357, 50gs, renetti, sykov и akimbo варианты. Видео снято на кастомной карте, не gm_flatgrass, поиск здания на flatgrass брошен по совету внешнего консультанта, вместо него спавнился проп.
- Артефакты: кадры видео Temp\opencode\video-frames\frame-0..10.jpg; скрины клетки Temp\opencode\camclip\ shot_* до фикса, shot_fix_* промежуточный фолбэк в глаза который пользователь отверг видом спины, shot_fix2_* только blend 0 тоже отвергнут, shot_fix3_* рабочий вид оружия который принят только для сценария стена 10 юнитов питч 89 бедро.
- Продолжить ровно с этого места: 0) гарантировать свободный инстанс игры, чужие процессы не убивать, при чужой игре ждать или стоп с блокером; 1) дочитать CalcView от camWeight до return VIEW_DATA и ветку StartSolid; 2) сценарии минимум стена 14 и 18 юнитов питч 89 и 60 бедро, спиной к стене вплотную с поворотом вниз, ADS X16 питч 60 и 89 на 18 и 10, быстрый свип питча на ходу при transition 20; 3) на каждом MCP screenshot и при необходимости ручной повтор трейса через lua_exec с fraction и hitPos от ног; 4) кандидат фикса если скрины подтвердят: единая логика для Hit в теле и StartSolid, проверка объёма тела по фактическому OBB игрока расширенному радиусом трейса 3.5 вместо магических радиуса 10 и высоты 72, фолбэк всегда blend 0 плюс drawBody false плюс hideVM false на этот кадр; 5) кейс 20 или переписать кейс 14 под новый инвариант, красный прогон, минимальная правка, зелёный прогон, повторные скрины тех же сценариев с критерием ствол виден и нет ни внутренностей ни спины, иначе без коммита; 6) glualint, LuaLS, коммит и пуш.
- Замер smooth туда же в игровую сессию: прочитать где CFG.smooth реально влияет на скорость, сэмплировать camWeight или smoothHead поля покадрово при переходе бедро и ADS через +attack2 и -attack2 на значении пользователя 1 и контрастном 50, вернуть число кадров перехода и первые сэмплы кривой, после замера вернуть smooth в значение из client.vdf.

## Проверенные живо настройки, кроме smooth

- Без -mcp порт 27080 за 60 секунд не слушался ни разу, с -mcp слушается и MCP отвечает, флаг работает.
- Серверные дефолты живьём: sv_immersive_cam_2=1 ads=1 hands_only=0 hands_max_mass=150 hands_loadout=1 allow_push=1 door_kick=1.
- sv_immersive_cam_2 0 на сервере дал false на клиенте через FCVAR_REPLICATED в IC2._I.SV_CVARS.enable и обратно true при возврате.
- sv_ic2_hands_max_mass 9999 упёрся в потолок 500 от CreateConVar и вернулся на 150.
- Клиентские cl_immersive_cam_fov_scale в границах BOUNDS 0.85 и 1.15 менял кэш IC2._I.CFG.fov_scale в обе стороны, hide_viewmodel менял кэш CFG.hide_viewmodel true/false обратно. Именно smooth как скорость перехода ещё не измерен.

## Прочее окружение

- Сон системы отключён пользователем через powercfg standby-timeout-ac 0 и dc 0, запрос показывал оба текущих индекса 0x00000000. Вернуть: powercfg /change standby-timeout-ac 30 и dc 30 по вкусу.
- Временные артефакты в C:\Users\n300l\AppData\Local\Temp\opencode\: camclip скрины, video-frames, test-glua-gate.mjs, luals-check*.txt, settings-check сниппеты A/B.
- Стоимость для пользователя уже была озвучена им как около 25 рублей к моменту середины работ, дальше не раздувать: не плодить клетки без крайней нужды, переиспользовать живые сессии, не запускать игру без необходимости.

## Порядок продолжения одной строкой

Сначала сварные массы с красного прогона до коммита и пуша, потом остаточный клиппинг камеры со StartSolid и ADS сценариями и замером smooth в той же сессии, каждый фикс только с красным кейсом, зелёным прогоном, lint EXIT=0, LuaLS одной строкой, коммитом и пушем с проверкой ls-remote.

## Обновление при возобновлении

- HEAD до обновления: `867e9e4` (`867e9e44cdd101adf9ba5136f52a54c42cfe7aa7`), уже запушен, `ls-remote HEAD` совпадал с `rev-parse HEAD`.
- Сварные массы закрыты: красный прогон PASS 18 FAIL 1, зелёный PASS 19 FAIL 0, формула суммы в `lua/weapons/ic2_hands.lua` строки 629-641.
- Остаточный клиппинг камеры открыт: пользователь сообщил, что после `07548f3` баг всё ещё воспроизводится в обычной игре. Разбор StartSolid и ADS не выполнен, замер smooth не выполнен. Предварительная разведка только grep: `camWeight` строки 610-617 через `math_Approach`, `CFG.smooth` строка 722 `damp` для `smoothHeadP/Y/R` отдельно от `camWeight`, ветка `StartSolid` около 913 главный подозреваемый.
- Фактическое состояние на момент обновления 2026-12-23 ~23:46: `git status --short` пуст, `git diff --stat` пуст, процессов `gmod_win64` нет, порт 27080 свободен. Правок от остановленной клетки камеры в дереве нет.
- Порядок продолжения: сначала камера со сценариями из основного раздела чекпоинта и замером smooth в той же игровой сессии, потом всё остальное по списку рисков из чекпоинта, если останется.
