# app-standard-layout Specification

## Purpose

讓每個 macOS App 裝在使用者找得到的同一個位置，命令、輔助 App 與資料的安排一致，並說明哪裡刻意與標竿不同。

## Requirements

### Requirement: One standard layout for Mac apps

The plugin SHALL keep one rule that says where a macOS app is installed, how its command and helper apps are packaged, and where it keeps its data. The rule SHALL name `/Applications` as the place of the app, with a path that does not contain the version. The command and the helper apps SHALL be inside the app. The rule SHALL state each point where it differs from the reference app, with the reason. The rule SHALL cover only Mac apps that are downloaded directly or installed by a plugin. The skills about apps SHALL refer to this rule and SHALL NOT repeat it.

No executable check: the requirement is about what a rule's text tells Claude to do; a review reads it.

#### Scenario: A new app with a command

- **WHEN** a Mac app also offers a command
- **THEN** the program of the command is inside the app and only a link to it is outside


<!-- @trace
source: idd-127-app-standard
updated: 2027-01-01
code:
  - plugins/harness-devtools/rules/mcp-binary-distribution.md
  - plugins/harness-devtools/skills/app-create/SKILL.md
  - plugins/harness-devtools/skills/app-deploy/SKILL.md
  - plugins/harness-devtools/CHANGELOG.md
  - plugins/harness-devtools/skills/app-update/SKILL.md
  - plugins/harness-devtools/rules/app-standard.md
-->

---
### Requirement: A plugin that installs an app names the place

A plugin that installs a macOS app SHALL state the place in the plugin and in its README. It SHALL update a copy that is already installed in an Applications folder instead of adding a second one. When it cannot write to `/Applications` it SHALL stop and say why, and SHALL NOT install the app elsewhere on its own.

No executable check: the requirement is about what a rule's text tells Claude to do; a review reads it.

#### Scenario: A copy in the personal Applications folder

- **WHEN** the app is already installed in `~/Applications`
- **THEN** the plugin updates that copy and installs no second one

#### Scenario: A copy in both Applications folders

- **WHEN** the app is installed in `/Applications` and in `~/Applications`
- **THEN** the plugin stops, names both copies with their versions, and changes neither

#### Scenario: No permission to write

- **WHEN** the account cannot write to `/Applications`
- **THEN** the plugin stops, says why, and installs nothing

<!-- @trace
source: idd-127-app-standard
updated: 2027-01-01
code:
  - plugins/harness-devtools/rules/mcp-binary-distribution.md
  - plugins/harness-devtools/skills/app-create/SKILL.md
  - plugins/harness-devtools/skills/app-deploy/SKILL.md
  - plugins/harness-devtools/CHANGELOG.md
  - plugins/harness-devtools/skills/app-update/SKILL.md
  - plugins/harness-devtools/rules/app-standard.md
-->