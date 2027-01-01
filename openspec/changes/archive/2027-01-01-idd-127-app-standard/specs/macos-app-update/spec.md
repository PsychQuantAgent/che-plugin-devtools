## MODIFIED Requirements

### Requirement: 原位更新與復原

技能 SHALL 要求辨識安裝位置、版本與簽章，先備妥新版，待新版成功啟動後才清除舊版。首次安裝 SHALL 放在 `/Applications`，除非使用者指定別的位置。安裝程式以前用的其他位置 SHALL 搬到 `/Applications`。

No executable check: 這條要求是技能的文字要 Claude 怎麼做，由審查閱讀。

#### Scenario: 有可更新的舊版

- **WHEN** 個人或共用應用程式資料夾有唯一可辨識的舊版
- **THEN** 沿用舊版位置與設定，正常結束舊版，再由原位置啟動新版

#### Scenario: 首次安裝

- **WHEN** 沒有裝過，使用者也沒有指定位置
- **THEN** 裝在 `/Applications`；沒有寫入權限時停下並說明原因

#### Scenario: 同名衝突或無法啟動

- **WHEN** 遇到身分不符、位置不明、降版或新版未能啟動
- **THEN** 停止覆寫，已交換的版本須回復或保留可取回的備份
