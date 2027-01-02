# idle-processor-use Specification

## Purpose

A program that nobody uses does not use the processor, and one that does is found before it is released.

## Requirements

### Requirement: An idle program is measured by its processor time

`check-cpu.swift` SHALL measure the processor time that a program and its descendants use while nobody asks the program for anything, and compare it with a limit in percent of one core. The limit SHALL be 0.01 for an MCP server, because every open session starts a copy of it, and 0.1 for any other program. It SHALL count descendants that ended during the measurement and descendants that detached themselves; one that detached within a tenth of a second and whose environment macOS hides MAY be missed. Output without end SHALL NOT make the program look idle. For an MCP server it SHALL first complete `initialize` and `tools/list`; an answer that is an error SHALL count as not measured, except that a server without tools does not know `tools/list`. It SHALL end with 0 within the limit, 1 over it, and 2 when nothing was measured, with the reason; 2 is never a pass. After the measurement, also when it is stopped by a signal, no process that came from it SHALL still run.

#### Scenario: A server is measured

- **WHEN** `check-cpu.swift --mcp` is run with a server
- **THEN** the exit status says whether an idle copy stays within the limit

##### Example: servers and answers

| Server after `tools/list` | Exit |
| ------------------------- | ---- |
| waits for its input | 0 |
| asks its input again and again | 1 |
| works for 20 ms once a second | 1 |
| starts another program twice a second, and waits for it | 1 |
| ends | 2 |
| answered with an error | 2 |
| starts a program that detaches itself and loops | 1 |

##### Example: a server that needs a key

- **GIVEN** a server that prints `no key was given` and ends before it answers
- **WHEN** it is measured
- **THEN** the exit status is 2 and the text of the server is shown


<!-- @trace
source: idd-119-idle-cpu
updated: 2026-12-27
code:
  - plugins/harness-devtools/docs/idle-cpu.md
  - plugins/harness-devtools/skills/cli-new-app/SKILL.md
  - plugins/harness-devtools/skills/mcp-check-cpu/SKILL.md
  - plugins/harness-devtools/CLAUDE.md
  - plugins/harness-devtools/skills/cli-deploy/SKILL.md
  - plugins/harness-devtools/skills/mcp-deploy/SKILL.md
  - plugins/harness-devtools/skills/mcp-new-app/SKILL.md
  - README.md
  - plugins/harness-devtools/skills/mcp-test/SKILL.md
  - plugins/harness-devtools/scripts/one-release.sh
  - plugins/harness-devtools/skills/app-deploy/SKILL.md
  - plugins/harness-devtools/skills/mcp-update/SKILL.md
  - plugins/harness-devtools/skills/app-check-cpu/SKILL.md
  - plugins/harness-devtools/rules/mcp-binary-distribution.md
  - plugins/harness-devtools/docs/design-principles.md
  - plugins/harness-devtools/scripts/check-cpu.swift
  - plugins/harness-devtools/CHANGELOG.md
  - plugins/harness-devtools/README.md
  - plugins/harness-devtools/scripts/test-mcp-new-app-template.sh
  - plugins/harness-devtools/scripts/test-one-release.sh
  - plugins/harness-devtools/scripts/test-check-cpu.sh
  - plugins/harness-devtools/skills/cli-check-cpu/SKILL.md
-->

---
### Requirement: A release does not go out with a program that is not quiet

`mcp-deploy`, `cli-deploy` and `app-deploy` SHALL measure the program that will be released, for a command line tool each mode that keeps running, and SHALL stop when it is over the limit or was not measured. A user who has seen the number MAY decide to release anyway; the skill SHALL NOT decide that. `one-release.sh prepare` SHALL measure every program that `idle` in `.harness-release.json` names, SHALL refuse a release that is over the limit, and SHALL end with 1 when one was not measured, unless the user, having seen the answer, gave `--accept-idle-cpu`. Without `idle` it SHALL say that nothing was measured.

#### Scenario: A release is prepared

- **WHEN** `one-release.sh prepare` has built the files
- **THEN** a program over the limit ends the preparation, and the branch and the files are as before

##### Example: a busy server

- **GIVEN** `"idle": [{"asset": "ToolMCP", "as": "mcp"}]` and a ToolMCP that loops after `tools/list`
- **WHEN** `prepare` runs
- **THEN** the exit status is 3 and nothing is prepared

<!-- @trace
source: idd-119-idle-cpu
updated: 2026-12-27
code:
  - plugins/harness-devtools/docs/idle-cpu.md
  - plugins/harness-devtools/skills/cli-new-app/SKILL.md
  - plugins/harness-devtools/skills/mcp-check-cpu/SKILL.md
  - plugins/harness-devtools/CLAUDE.md
  - plugins/harness-devtools/skills/cli-deploy/SKILL.md
  - plugins/harness-devtools/skills/mcp-deploy/SKILL.md
  - plugins/harness-devtools/skills/mcp-new-app/SKILL.md
  - README.md
  - plugins/harness-devtools/skills/mcp-test/SKILL.md
  - plugins/harness-devtools/scripts/one-release.sh
  - plugins/harness-devtools/skills/app-deploy/SKILL.md
  - plugins/harness-devtools/skills/mcp-update/SKILL.md
  - plugins/harness-devtools/skills/app-check-cpu/SKILL.md
  - plugins/harness-devtools/rules/mcp-binary-distribution.md
  - plugins/harness-devtools/docs/design-principles.md
  - plugins/harness-devtools/scripts/check-cpu.swift
  - plugins/harness-devtools/CHANGELOG.md
  - plugins/harness-devtools/README.md
  - plugins/harness-devtools/scripts/test-mcp-new-app-template.sh
  - plugins/harness-devtools/scripts/test-one-release.sh
  - plugins/harness-devtools/scripts/test-check-cpu.sh
  - plugins/harness-devtools/skills/cli-check-cpu/SKILL.md
-->

---
### Requirement: A plugin does not go out with a program that is not quiet

A plugin SHALL NOT use the processor while nobody uses it. Four parts of a plugin can keep running, and only these: an MCP server, a language server, a monitor, and a program that a hook or a skill leaves in the background. `plugin-create`, `mcp-to-plugin` and `plugin-deploy` SHALL measure each of them, also when the program was measured before and when it has no release, and `plugin-update` SHALL measure those that changed before it pushes. The limit SHALL be 0.01, because every open session can start a copy, and 0.1 for a program of which the whole computer has one copy only. A language server SHALL be measured in a session that uses it: before its first request it does nothing. The skill SHALL stop when one is over the limit or was not measured. A user who has seen the result MAY decide to go on; the skill SHALL NOT decide that. An MCP server at a web address is not measured.

#### Scenario: A plugin is about to be released

- **WHEN** `plugin-deploy` checks a plugin that has one of the four parts
- **THEN** it measures each, and a part that is over the limit or was not measured stops the release

##### Example: answers of the measurement

| The plugin has | Exit status of the measurement | The release |
| -------------- | ------------------------------ | ----------- |
| skills only | not measured | goes on, and the list says that nothing keeps running |
| one MCP server | 0 | goes on, with the line in the list |
| one MCP server | 1 | stops |
| one MCP server | 2 | stops |


<!-- @trace
source: idd-138-plugin-idle-cpu
updated: 2027-01-03
code:
  - plugins/harness-devtools/skills/plugin-health/SKILL.md
  - plugins/harness-devtools/CLAUDE.md
  - plugins/harness-devtools/README.md
  - plugins/harness-devtools/skills/mcp-to-plugin/SKILL.md
  - plugins/harness-devtools/docs/idle-cpu.md
  - README.md
  - plugins/harness-devtools/docs/design-principles.md
  - plugins/harness-devtools/scripts/test-plugin-health-snippets.sh
  - plugins/harness-devtools/CHANGELOG.md
  - plugins/harness-devtools/rules/plugin-idle-cpu.md
  - plugins/harness-devtools/skills/plugin-create/SKILL.md
  - plugins/harness-devtools/skills/plugin-deploy/SKILL.md
-->

---
### Requirement: Running copies of a program are added up

`plugin-health` SHALL list the programs below Claude Code that run in two or more copies for at least ten minutes each and average more than 0.01% of a core per copy since they started, with the sum of all copies, the largest sum first. It SHALL only read the list of processes, and SHALL NOT start or end a program. Parts of Claude Code itself are not listed. The average includes work for the user, so the skill SHALL measure a program before it calls it a problem.

#### Scenario: Servers of several sessions run

- **WHEN** several sessions are open and `plugin-health` looks at the running programs
- **THEN** a program that is small in each session is shown with the sum

##### Example: two sessions

- **GIVEN** two sessions that each run one copy of BusyMCP, which used 1% of a core for a day, and of QuietMCP, which used 0.1 seconds in a day
- **WHEN** the check runs
- **THEN** it prints `2.00% of a core in all, 2 copies, 1.000% each: BusyMCP` and nothing about QuietMCP

<!-- @trace
source: idd-138-plugin-idle-cpu
updated: 2027-01-03
code:
  - plugins/harness-devtools/skills/plugin-health/SKILL.md
  - plugins/harness-devtools/CLAUDE.md
  - plugins/harness-devtools/README.md
  - plugins/harness-devtools/skills/mcp-to-plugin/SKILL.md
  - plugins/harness-devtools/docs/idle-cpu.md
  - README.md
  - plugins/harness-devtools/docs/design-principles.md
  - plugins/harness-devtools/scripts/test-plugin-health-snippets.sh
  - plugins/harness-devtools/CHANGELOG.md
  - plugins/harness-devtools/rules/plugin-idle-cpu.md
  - plugins/harness-devtools/skills/plugin-create/SKILL.md
  - plugins/harness-devtools/skills/plugin-deploy/SKILL.md
-->