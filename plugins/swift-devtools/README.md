# swift-devtools

與 Swift 語言本身有關的工作：安裝、支援 Linux、編 Linux 的執行檔。

```bash
claude plugin marketplace add PsychQuantAgent/che-plugin-devtools
claude plugin install swift-devtools@che-plugin-devtools
```

| Skill | 我要… |
|---|---|
| `swift-devtools:swift-install` | 安裝、更新或切換 Swift；裝 Static Linux SDK |
| `swift-devtools:swift-linux-port` | 讓只能在 macOS 編譯的 package 也支援 Linux |
| `swift-devtools:swift-linux-build` | 在 Mac 上編出 Linux 的執行檔，使用者不必安裝 Swift |

順序通常是 `swift-install` → `swift-linux-port` → `swift-linux-build`；已經具備的就跳過。

## 不在這裡的

| 要做的事 | 用哪個 |
|---|---|
| 建立、發布命令列工具 | `harness-devtools` 的 `cli-new-app`、`cli-deploy` |
| 簽章與公證 | `harness-devtools` 的 `mcp-sign-pipeline`、`app-deploy` |
| SwiftUI、把 XCTest 改成 Swift Testing、效能分析 | Apple 的 Xcode plugin |

## 需要什麼

`swift-linux-build` 要在 Mac 上、有 swift.org 的工具鏈與同版本的 Static Linux SDK；驗證要有 Docker 或 Apple 的 `container`，或一台 Linux。找 SDK 的指令用到 `jq`（macOS 15 起內建）。

做法依 swift.org 的官方文件（2027-01-01 讀過），並在 ManuscriptTools/manuscript-tools 上實際走過：三個命令列工具，x86-64 與 ARM64，在 Debian 與 Alpine 執行過。

## License

MIT
