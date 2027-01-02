## Why

marketplace 可以用 `source` 指定要安裝的 tag，這樣合併到預設 branch 的改動要等發版才會到使用者手上。`plugin-deploy` 不認得這種設定：只改版本號，不改 tag 名稱，而且先推 commit、之後才打 tag（預設還不打）。照現在的步驟發布，使用者拿到的仍是舊版；自己先改好 tag 名稱的話，從 commit 推上去到 tag 推上去之間，沒有人裝得起來（#135）。

## What Changes

- `plugin-deploy` 發布時把 entry 的 `ref` 改成新版本的 tag，原本的 `sha` 拿掉。
- commit 與 tag 用一次 `git push --atomic` 推出去，不看 `harness-devtools.releaseTag`。
- 推送前的檢查拒絕「版本號升了，entry 還指向別的 tag」，也拒絕只推 commit 的呼叫者，所以 `plugin-update` 不會把這種 plugin 推壞。
- 檢查也看 marketplace.json 裡其他指向這個 repo 的 tag：這次推送會讓某個 entry 指向 `origin` 上沒有的 tag 時，不推。把一個 plugin 從 path 改成 tag 時，版本號沒有變，tag 也會一起推出去。

## Non-Goals

- entry 指向別的 repo 的 plugin（#73）。
- 沒有 tag 的舊版本不補打。
- 不決定什麼時候發版、版本號要升多少。

## Capabilities

### New Capabilities

- `release-of-a-pinned-plugin`: 用 tag 指定安裝版本的 plugin 怎麼發布。

### Modified Capabilities

（無）

## Impact

- Affected specs: `release-of-a-pinned-plugin` (new)
- Affected code:
  - Modified:
    - plugins/harness-devtools/scripts/plugin-release-check.sh
    - plugins/harness-devtools/scripts/release-tag.sh
    - plugins/harness-devtools/skills/plugin-deploy/SKILL.md
    - plugins/harness-devtools/README.md
    - plugins/harness-devtools/CHANGELOG.md
