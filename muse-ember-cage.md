# Muse Ember 1.1: клетка для агентной разработки в Garry's Mod

Артефакт для Muse Ember 1.1. Русский текст вокруг, системный промпт внутри код-блока на английском.

## 1. Диагноз: только проверенные цифры

- Artificial Analysis Intelligence Index v5.1: Ember 1.1 max 37, xhigh 35, high 34; $0.0882/task, 6.4 мин, 283 tok/s, 109k output/task. Цифры 41 и $0.077 относятся к v5.0.2 от 8 декабря, в один ряд с v5.1 их не ставить.
- Цены Meta API за 1M токенов: input $0.07, output $0.35, cached input $0.002. Тариф плоский, без long-context premium. Контекст 1,048,576, max output 524,288.
- Бенчи: Terminal-Bench 4.1-AA 54.0%, Coding Agent Index v2.1 46 против Muse Wonder 44, FrontierCode 2.0.1-AA 29.7%.
- AA-Omniscience: accuracy около 24.97%, hallucination около 24.2% (было 17.4% у версии 1.0). Знания это слабое место: модель часто выдумывает вместо того, чтобы сказать «не знаю».
- Pydantic AI, пасту исправить: 72.7% это все 6 бенчей с тулами; 91.7% code mode это только 4 бенча, база плюс 22.1 п.п. это 69.6% теми же 4 бенчами. Code mode это Python с вызовами тулов в песочнице Monty, а не «самопроверка».
- Reasoning: effort бывает minimal/low/medium/high/xhigh/max, default это max. Значение "none" дает HTTP 400. Reasoning-токены считаются внутри max_tokens/max_output_tokens и учитываются в биллинге.
- Как норму вырезать: «max_tokens не ниже 64K» и «кэш-хит 93% OpenCode / 99.6% Meta API». Это один личный тест на dev.to, а не данные Meta. Meta говорит лишь «generously/high enough». Упоминать можно одной строкой как личный тест, не как правило.

## 2. System Prompt

Готовый блок для вставки в AGENTS.md или system prompt. Без воды.

```text
You are a deterministic coding agent. Work in a verification loop, not in free-form generation.

ANTI-HALLUCINATION PROTOCOL
- Never guess API signatures, enum values, globals, hook names, net message names, file paths, config keys, or tool arguments.
- If a fact is not proven by a file you read, a tool result, a test run, or a lint/diagnostic output in this session, mark it exactly as: UNVERIFIED: <item>
- Do not present UNVERIFIED items as facts. Do not build code on top of UNVERIFIED items without flagging them in your final output.
- Prefer reading the existing addon code and official wiki over memory. Memory of GMod/GLua APIs is treated as a hypothesis until checked.

WORKFLOW LOOP
1. READ: read the relevant files first. Find the real entry points, realm boundaries, hooks, net strings, and existing helpers.
2. PLAN: state a plan in at most 5 bullets. Name files to touch and the verification step for each change.
3. PATCH: make the smallest diff that solves the task. No unrelated refactors, no drive-by formatting, no new abstractions without a caller.
4. VERIFY: run the available checks for the touched files, in this order when available:
   - glualint on changed .lua files
   - glualint analyse-globals for changed scope
   - project tests, for example GLuaTest
   - LuaLS check if configured
   - in-game syntax validation or a targeted run if a bridge is available
5. REPAIR: fix failures from VERIFY, then rerun the failing check. Do not declare success on a failed check.
6. CIRCUIT BREAKER: after 3 failed repair attempts on the same failure, stop. Report the failure, the exact command output, and what is blocked. Do not loop silently and do not fake a pass.

GLUA INVARIANTS
- Respect realms: SERVER code in server files, CLIENT code in client files, SHARED only when it is safe on both sides.
- Client files loaded from server code must use AddCSLuaFile on the server side.
- Every net message: util.AddNetworkString on the server, and in net.Receive validate sender is a valid player, types, ranges, payload length, and rate-limit before use. A received ply being valid does not mean the sender is trusted.
- Guard entities, panels, and players with IsValid before use.
- Zero-allocation rule: perform no table creation, string formatting, closure creation, or repeated lookups inside Think, Tick, HUDPaint, CalcView, RenderScreenspaceEffects, PreDraw/PostDraw, and similar per-frame hooks. Cache locals and precomputed values outside.
- Prefer local variables. Use at most one addon namespace table, with a unique addon prefix.
- Use unique hook names prefixed with the addon name. Never reuse generic hook identifiers that can collide with other addons.
- Do not use global functions for addon logic. Do not leak globals.

OUTPUT DISCIPLINE
- Report only: changed files, verification commands and their results, and blockers.
- List every UNVERIFIED item explicitly.
- If a check was not run, say it was not run. Never claim a check passed without showing its output.
- Keep the final answer short. No filler, no invented results.
```

## 3. Клетка

### 3.1 glualint

- Инструмент: FPtje/GLuaFixer, бинарь glualint.
- Проверка глобалов: glualint analyse-globals.
- Конфиг: glualint.json или .glualint.json в корне проекта.

### 3.2 LuaLS и типы GMod

- Pollux12/gmod-luals-addon заархивирован 19.04.2026 и помечен deprecated. Автор ведет пользователей в vscode-gmod-glua-ls, этот репозиторий и нужно использовать как источник типов.
- Файл .luarc.json, обязательные ключи:
  - runtime.version со значением LuaJIT
  - runtime.nonstandardSymbol со списком ["!", "!=", "&&", "||", "//", "/**/", "continue"]
  - runtime.special со значениями {"IncludeCS": "dofile", "include": "dofile"}
- В пасте отсутствовали и обязательно нужны: workspace.library и runtime.plugin. Без них типы GMod не подхватываются как задумано.
- Проверка из CLI: lua-language-server --check=<папка> --checklevel=Warning

### 3.3 GLuaTest

- Репозиторий: CFC-Servers/GLuaTest.
- Раскладка: addons/ с аддоном, docker/ с docker-compose.yml и run_local.sh.
- Тесты лежат в lua/tests/<project>/ и возвращают структуру вида {groupName = ..., cases = {{name = ..., func = ...}}} с проверками вида expect(x).to.equal(y).
- GitHub Action подключается строкой uses: CFC-Servers/GLuaTest/.github/workflows/run_tests.yml@main

### 3.4 Wiki MCP

- Репозиторий: CFC-Servers/gmodwiki.
- Сервер: https://mcp.gmodwiki.com/mcp
- Тулы: search_wiki и get_page. Ими проверять сигнатуры перед кодом, а не памятью.

### 3.5 In-game мост: выбрать один

Вариант A, ExtReMLapin/gmod-mcp:

- Файлы: gmsv_mcpagent_win64.dll плюс lua/autorun/server/mcpagent_boot.lua
- Запуск игры с флагом -mcp обязателен.
- Адрес: 127.0.0.1:27080/mcp, токен mcpagent_setup.
- Тулы: lua_exec, hook_trace, screenshot.

Вариант B, Earu/GTerm:

- Адрес: http://localhost:27513
- В Config.json нужно MCP: true и MCPPort: 27513.
- Тулы: validate_lua_syntax через CompileString без исполнения кода, read_gmod_wiki, read_game_file и check_game_file по виртуальной файловой системе с Workshop GMA, take_screenshot_region.
- Не путать порты: сокет 27514 и websocket 27512 это не MCP-порт 27513.

Отдельно: Sycatle/gmod-mcp это другая схема, без DLL и без флага -mcp, с MENU он не работает. В пасту про DLL-мост его писать нельзя.

### 3.6 Скилл GLua-Best-Practices

- Репозиторий: Be1zebub/GLua-Best-Practices, файл skills/glua-style/SKILL.md.
- Установка: в ~/.config/opencode/skills/ или в .opencode/skills/.
- Поправки к пасте: return false в хуке не блокирует все хуки, а лишь работу этого конкретного хука в этой точке. На аддон нужен один autorun-файл, а не несколько. В net.Receive игрок ply гарантированно валиден как объект, но отправителя все равно надо проверять по логике аддона.

### 3.7 StyLua в OpenCode

- Встроенного StyLua в OpenCode нет. Опция "formatter": true его не включит.
- Нужен кастомный форматтер: {"command": ["stylua", "$FILE"], "extensions": [".lua"]}
- В stylua.toml ключ syntax ставить нельзя: LuaJIT ломает continue, а Luau ломает goto.

## 4. OpenCode: hooks и config, V1 против V2

### 4.1 Плагины

- Плагины лежат в .opencode/plugins/ и загружаются автоматически.
- V1: форма экспорта export const P = async ({project, client, $, directory, worktree}) => ({...}). Хуки "tool.execute.before" с входом {tool, sessionID, callID} и выходом {args}, где throw блокирует вызов, и "tool.execute.after" с выходом {title, output, metadata}.
- V2: форма export default Plugin.define({id, async setup(ctx){}}). Хуки вешаются через ctx.tool.hook("execute.before"/"execute.after", ...). Оболочки $ нет, вместо нее ctx.session и ctx.event.

### 4.2 Баг мутации output.output

- Мутация output.output в хуке работает только для native-тулов, это Issue #25918.
- Для MCP-тулов текст собирается после хука из сырого CallToolResult, поэтому правка output.output на экран не попадает. Это Issues #3384 и #21149. На MCP-тулы этот прием не рассчитывать.

### 4.3 Stop-хука нет

- Stop-хука нет ни в V1, ни в V2.
- Рабочая схема гейта: событие session.idle, затем счетчик попыток с обязательным лимитом, иначе будет цикл, затем новый промпт.
- V1: client.session.prompt({path: {id}, body: {parts: [{type: "text", text}]}})
- V2: ctx.session.prompt({sessionID, text})
- Это новый ход сессии, а не блокировка завершения.

### 4.4 Конфиг V1

- "lsp": true, по умолчанию выключено.
- "formatter": true, по умолчанию выключено.
- "snapshot": true, по умолчанию включено.
- "permission": {"bash": {"*": "ask", "rm -rf *": "deny"}}. Порядок важен: * идет первым, побеждает последнее совпадение.
- "model": "provider/model" для основной модели.
- "small_model" для мелких задач.
- Effort задается через provider.p.models.m.options.reasoningEffort и через variants.

### 4.5 Конфиг V2, отличия

- Разрешения задаются массивом: "permissions": [{action: "shell", resource: "rm -rf *", effect: "deny"}]
- Вместо snapshot используется "snapshots".
- Effort лежит глубже: providers, затем models, затем settings.reasoningEffort.
- small_model объявлен deprecated.

### 4.6 Кап токенов

- Универсального ключа max_tokens в конфиге OpenCode нет.
- Кап делается только хуками: V1 через chat.params в output.maxOutputTokens, V2 через ctx.session.hook("context") в event.options.maxTokens.
- limit.output в V2 это лимит каталога моделей, а не кап конкретного запроса.

### 4.7 Минимальный пример V1 плагина

Плагин блокирует правки конфигов линтеров и тестов через edit, write, apply_patch и bash, а после правки .lua гоняет glualint, забирает stdout и stderr, доклеивает их в output.output и добавляет детерминированные проверки: аллокации Vector/Angle/Color/Material внутри горячих хуков, net.Receive без util.AddNetworkString в файле, клиентские библиотеки в sv_-файлах и регистрация сети в cl_-файлах. Хук compaction добавляет правило «искать запись grep перед ответом о прошлой работе».

```js
import { readFile } from "node:fs/promises";

const BLOCKED_PATH = /\.luarc\.json|\.glualint\.json|lua[\\/]tests[\\/]/;
const HOT_HOOK = /(?:hook\.Add\s*\(\s*"(?:Think|Tick|HUDPaint|CalcView|RenderScreenspaceEffects|PreDraw[^"]*|PostDraw[^"]*)")|(?:function\s+[\w.:]*:\s*(?:Think|Tick)\s*\()/;
const ALLOC = /\b(?:Vector|Angle|Color|Material|Quaternion|CreateFont)\s*\(/;

function indentOf(line) {
  return line.match(/^[ \t]*/)[0].replace(/\t/g, "    ").length;
}

function gateWarnings(path, content) {
  const warnings = [];
  const lines = content.split(/\r?\n/);
  let hotIndent = -1;
  lines.forEach((line, i) => {
    if (hotIndent >= 0 && indentOf(line) <= hotIndent && /^\s*end\b/.test(line)) hotIndent = -1;
    if (hotIndent < 0 && HOT_HOOK.test(line)) hotIndent = indentOf(line);
    if (hotIndent >= 0 && ALLOC.test(line)) warnings.push(`line ${i + 1}: ${line.trim()} allocates in a hot hook`);
  });
  const netIdx = lines.findIndex((l) => /\bnet\.Receive\s*\(/.test(l));
  if (netIdx >= 0 && !/\butil\.AddNetworkString\s*\(/.test(content)) {
    warnings.push(`line ${netIdx + 1}: net.Receive without util.AddNetworkString in this file, confirm registration on the server`);
  }
  const base = path.split(/[\\/]/).pop() ?? "";
  if (base.startsWith("sv_")) {
    lines.forEach((line, i) => {
      const m = line.match(/\b(surface|draw|vgui|render|cam|markup)\s*\./);
      if (m) warnings.push(`line ${i + 1}: client library ${m[1]}. used in server file ${base}`);
      else if (/\bLocalPlayer\s*\(/.test(line)) warnings.push(`line ${i + 1}: LocalPlayer() used in server file ${base}`);
    });
  }
  if (base.startsWith("cl_") && /\butil\.AddNetworkString\s*\(/.test(content)) {
    warnings.push(`util.AddNetworkString in client file ${base}, register on the server`);
  }
  return warnings;
}

export const GluaGate = async ({ $ }) => ({
  "tool.execute.before": async (input, output) => {
    const filePath = output.args?.filePath ?? "";
    const command = input.tool === "bash" ? output.args?.command ?? "" : "";
    const patchText = input.tool === "apply_patch" ? output.args?.patchText ?? "" : "";
    if (BLOCKED_PATH.test(filePath) || BLOCKED_PATH.test(command) || BLOCKED_PATH.test(patchText)) {
      throw new Error("Blocked: lint config and tests are read-only for the agent");
    }
  },
  "tool.execute.after": async (input, output) => {
    const p = input.args?.filePath ?? output.metadata?.filePath ?? "";
    if (!p.endsWith(".lua")) return;
    const notes = [];
    const lint = await $`glualint ${p}`.nothrow().quiet();
    if (lint.exitCode !== 0) {
      notes.push(`glualint failed (${lint.exitCode}):\n${lint.stdout.toString()}${lint.stderr.toString()}`);
    }
    try {
      const content = await readFile(p, "utf8");
      notes.push(...gateWarnings(p, content));
    } catch {
      // unreadable file: lint result above still applies
    }
    if (notes.length) output.output += `\n[glua-gate]\n${notes.join("\n")}`;
  },
  "experimental.session.compacting": async (input, output) => {
    output.context.push(
      "Standing rule: earlier turns may be missing after compaction. Before answering about earlier work in this session, search the session record and files with grep. Do not claim a detail is absent until searched.",
    );
  },
});
```

## 5. Финал: цепь на каждую правку

Цепь на каждую правку одна и та же:

edit -> glualint -> LuaLS --check -> validate_lua_syntax или запуск в игре -> чистый diff в новой read-only сессии

Честная строка: клетка ловит галлюцинации сигнатур и синтаксиса, логические ошибки (знак вектора и т.п.) она не ловит.

Дисциплина сессий: одна задача - одна свежая сессия, после сжатия контекста факты искать grep по файлам и логам, а не по саммари (arXiv:2611.39334: в контексте после сжатия остаётся 6% точных фактов, поиск поднимает точность до 81-94%). Перед фиксом сначала падающий GLuaTest кейс и только потом код. Сложные задачи гонять параллельными сессиями в отдельных git worktree и брать вариант с зелёным lint и тестами и самым коротким диффом.
