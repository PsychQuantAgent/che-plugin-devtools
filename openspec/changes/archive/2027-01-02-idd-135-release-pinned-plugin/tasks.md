## 1. 檢查

- [x] 1.1 `plugin-release-check.sh publish` 比對 entry 與要推的版本，印出 `PUSH_WITH_TAG:`，滿足 A release moves the tag that the marketplace installs；驗證：`test-plugin-release-check.sh`，Example「what may be pushed」逐列。
- [x] 1.2 `publish` 看每一個指向這個 repo 的 `ref`，滿足 No push leaves an entry with a tag that is not there；驗證：`test-plugin-release-check.sh`，Example「no push leaves a tag out」逐列。

## 2. 推送

- [x] 2.1 `release-tag.sh --with-branch`，滿足 The commit and its tag arrive together；驗證：`test-release-tag.sh`，Example「both or neither」逐列，bash 5 與 `/bin/bash` 各跑一次。
- [x] 2.2 `plugin-deploy` Step 5、6、7、7.5 與回報；驗證：`test-deploy-tag-fences.sh`，Example「the push step of plugin-deploy」在 bash 與 zsh 執行 SKILL.md 裡的那一段。

## 3. 文件

- [x] 3.1 README 的 release-tag 一節、CHANGELOG；驗證：`check-skill-references.sh`。
