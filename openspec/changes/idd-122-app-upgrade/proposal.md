## Why

`app-create` 與 `app-deploy` 做出來、從 GitHub Release 下載的 App，使用者會停在安裝時的版本。沒有任何技能會提出「怎麼更新」，而第一個發布版沒有更新機制時，裝了它的人之後也收不到（#122）。

## What Changes

- 題目目錄新增 `update_prompt`：有新版時要不要在 App 裡提示，本人按一下才更新。只有發布到 GitHub Release 的 macOS App 才適用。
- 題目可以依賴另一題的答案（`requires`）。
- 新增範本 `update-prompt`，以 Sparkle 查新版、核對、替換與重新開啟，沙盒裡的 App 也能用。
- 新增技能 `app-upgrade`：讀 App 的現況，沒有更新機制時主動提出，記下決定，加上機制，並測試更新失敗時舊版不變。
- `app-deploy` 對用這個範本的 App 產生並發布更新清單。
- 新增一支真的更新一次的測試腳本。

## Non-Goals

- 不做背景自動安裝：更新會中斷正在做的事，而當下沒有人在看。
- 不取代 App 已經有的更新機制。
- 不處理 TestFlight 與 App Store 的 App，由 Apple 更新。

## Capabilities

### New Capabilities

- `app-update-design`: 替 App 設計更新程序的技能要做什麼、哪些要先問。

### Modified Capabilities

- `app-decisions`: 新的題目，以及依賴另一題答案的題目。
- `app-templates`: 更新提示的範本。
- `app-direct-distribution`: 發布時附上更新清單。
- `app-creation`: 決定提供更新提示時，第一次發布之前要加上。

## Impact

- Affected specs: `app-update-design` (new), `app-decisions`, `app-templates`, `app-direct-distribution`, `app-creation`
- Affected code:
  - New:
    - plugins/harness-devtools/skills/app-upgrade/SKILL.md
    - plugins/harness-devtools/templates/app/update-prompt/
    - plugins/harness-devtools/skills/app-deploy/references/update-feed.md
    - plugins/harness-devtools/scripts/test-app-update-template.sh
  - Modified:
    - plugins/harness-devtools/app-tools/Sources/AppTools/Catalog.swift
    - plugins/harness-devtools/app-tools/Sources/AppTools/Decisions.swift
    - plugins/harness-devtools/app-tools/Tests/AppToolsTests/DecisionsTests.swift
    - plugins/harness-devtools/app-tools/Tests/AppToolsTests/TemplatesTests.swift
    - plugins/harness-devtools/templates/app/question-catalog.json
    - plugins/harness-devtools/skills/app-create/SKILL.md
    - plugins/harness-devtools/skills/app-update/SKILL.md
    - plugins/harness-devtools/skills/app-deploy/SKILL.md
    - plugins/harness-devtools/README.md
    - plugins/harness-devtools/CHANGELOG.md
  - Removed: (none)
