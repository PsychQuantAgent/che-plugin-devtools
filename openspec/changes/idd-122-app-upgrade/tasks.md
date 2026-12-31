## 1. 決定檔

- [ ] 1.1 題目可以依賴另一題，滿足 A question can depend on another answer；驗證：`DecisionsTests` 的五種 `distribution`、`set` 被拒絕、記錄保留、目錄寫錯。
- [ ] 1.2 題目目錄加 `update_prompt`，滿足 Question catalog 與 Decisions match the code；驗證：`DecisionsTests` 決定要而程式沒有時以 5 結束。

## 2. 範本

- [ ] 2.1 `update-prompt` 的設定滿足 An update is installed only after a click；驗證：`TemplatesTests` 讀 Info.plist。
- [ ] 2.2 `update-prompt` 的程式滿足 Templates compile、The installed app decides which update it trusts 與 The app can finish its work before it is replaced；驗證：`test-app-update-template.sh` 建置沙盒 App，更新一次，並試五種要被拒絕的更新。

## 3. 技能與文件

- [ ] 3.1 新增 `app-upgrade`，滿足 Propose an update process、The signing key belongs to the user、Try the update before the first release；驗證：內容審查與 `check-skill-references.sh`。
- [ ] 3.2 `app-create`、`app-update`、`app-deploy` 銜接，滿足 Publish the update feed with the release 與 Add the feature that was chosen；驗證：內容審查。
- [ ] 3.3 README、CHANGELOG；驗證：技能數與實際相同。
