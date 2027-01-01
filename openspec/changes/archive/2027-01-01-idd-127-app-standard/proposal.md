## Why

harness-devtools 沒有寫 macOS App 要裝在哪裡，每個 plugin 自己決定。Che VPN 的 plugin 因此把 App 裝在隱藏的資料夾，使用者找不到（#127）。

## What Changes

- 新增一份規則：App 的標準安排，以 Orca 為標竿。App 裝在 `/Applications`，命令與輔助 App 包在裡面。
- 寫明 plugin 安裝 App 時要做的事：指定位置、沿用已裝的那一份、不能寫入時停下。
- `app-update` 首次安裝改放 `/Applications`。

## Non-Goals

- 不搬動使用者已經裝在「應用程式」資料夾裡的 App。
- 不改既有的 App 範本。

## Capabilities

### New Capabilities

- `app-standard-layout`: macOS App 的位置、命令、輔助 App 與資料怎麼安排。

### Modified Capabilities

- `macos-app-update`: 首次安裝的位置。

## Impact

- Affected specs: `app-standard-layout` (new), `macos-app-update`
- Affected code:
  - New:
    - plugins/harness-devtools/rules/app-standard.md
    - .claude/rules/app-standard.md
  - Modified:
    - plugins/harness-devtools/skills/app-update/SKILL.md
    - plugins/harness-devtools/skills/app-create/SKILL.md
    - plugins/harness-devtools/skills/app-deploy/SKILL.md
    - plugins/harness-devtools/rules/mcp-binary-distribution.md
    - plugins/harness-devtools/README.md
    - plugins/harness-devtools/CHANGELOG.md
