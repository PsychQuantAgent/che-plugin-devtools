## Why

閒置 CPU 的檢查接在 `mcp-*`、`cli-*`、`app-*` 的流程裡，`plugin-*` 沒有。當時的理由是 plugin 帶的 server 各自在發布時量過。還沒有 release、由原始碼裝起來用的 server 不符合這個前提：有一個裝了一天，每份閒置時用 0.497% 的核心，門檻是 0.01%（#138）。

## What Changes

- 新增規則 `rules/plugin-idle-cpu.md`：哪四種東西要量、什麼時候量、沒過怎麼辦。
- `plugin-create`、`mcp-to-plugin`、`plugin-deploy` 照它量，`plugin-update` 在有改到那些程式時量；超過或沒有量到時停下，由使用者決定。
- `plugin-health` 加總正在執行的程式用了多少 CPU。

## Non-Goals

- 不新增量測程式，沿用 `check-cpu.swift`。

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `idle-processor-use`: plugin 帶的程式也在範圍內。

## Impact

- Affected specs: `idle-processor-use`
- Affected code:
  - New:
    - plugins/harness-devtools/rules/plugin-idle-cpu.md
  - Modified:
    - plugins/harness-devtools/skills/plugin-create/SKILL.md
    - plugins/harness-devtools/skills/mcp-to-plugin/SKILL.md
    - plugins/harness-devtools/skills/plugin-deploy/SKILL.md
    - plugins/harness-devtools/skills/plugin-update/SKILL.md
    - plugins/harness-devtools/skills/plugin-health/SKILL.md
    - plugins/harness-devtools/scripts/test-plugin-health-snippets.sh
    - plugins/harness-devtools/docs/design-principles.md
    - plugins/harness-devtools/docs/idle-cpu.md
    - plugins/harness-devtools/CLAUDE.md
    - plugins/harness-devtools/README.md
    - plugins/harness-devtools/CHANGELOG.md
    - README.md
