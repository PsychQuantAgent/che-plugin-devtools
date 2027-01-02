## ADDED Requirements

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

### Requirement: Running copies of a program are added up

`plugin-health` SHALL list the programs below Claude Code that run in two or more copies for at least ten minutes each and average more than 0.01% of a core per copy since they started, with the sum of all copies, the largest sum first. It SHALL only read the list of processes, and SHALL NOT start or end a program. Parts of Claude Code itself are not listed. The average includes work for the user, so the skill SHALL measure a program before it calls it a problem.

#### Scenario: Servers of several sessions run

- **WHEN** several sessions are open and `plugin-health` looks at the running programs
- **THEN** a program that is small in each session is shown with the sum

##### Example: two sessions

- **GIVEN** two sessions that each run one copy of BusyMCP, which used 1% of a core for a day, and of QuietMCP, which used 0.1 seconds in a day
- **WHEN** the check runs
- **THEN** it prints `2.00% of a core in all, 2 copies, 1.000% each: BusyMCP` and nothing about QuietMCP
