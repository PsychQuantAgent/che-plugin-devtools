## MODIFIED Requirements

### Requirement: Templates compile

The launch-at-login template SHALL type-check for macOS 14 without project-specific code. The update-prompt template SHALL build in a sandboxed app with the current release of Sparkle.

#### Scenario: Type check

- **WHEN** the template test type-checks the template sources with a macOS 14 target
- **THEN** the check reports no error

## ADDED Requirements

### Requirement: An update is installed only after a click

The update-prompt template SHALL look for a new version at most once a day by itself, SHALL ask before it installs one, and SHALL NOT offer to install updates without asking. It SHALL work in an app that has the app sandbox. The version to use for Sparkle SHALL be looked up when the template is added.

#### Scenario: Settings of the template

- **WHEN** the template's Info.plist is read
- **THEN** automatic checks are on, and automatic installation is neither on nor offered

##### Example: the keys

- **GIVEN** the Info.plist of the template
- **WHEN** its update settings are read
- **THEN** `SUEnableAutomaticChecks` is true, `SUAllowsAutomaticUpdates` is false, `SUAutomaticallyUpdate` is absent, and `SUScheduledCheckInterval` is absent or at least 86400

### Requirement: The installed app decides which update it trusts

The template SHALL accept an update only when the key in the installed app signed both the update archive and the feed, and the feed names the app's own bundle identifier. It SHALL check the archive before it extracts it. An update that fails a check, or a version that is not newer, SHALL leave the installed app unchanged and working.

#### Scenario: Update of a sandboxed app

- **WHEN** a sandboxed app that uses the template finds a newer version that its key signed, and the user agrees
- **THEN** the app in place is the new version and has been opened again

##### Example: updates that are refused

| What the app is offered | Installed app afterwards |
|---|---|
| a feed whose text was changed after signing | unchanged |
| an archive that was changed after signing | unchanged |
| a feed and an archive signed with another key | unchanged |
| a feed for another bundle identifier, signed with the right key | unchanged |
| the installed version, or an older one | unchanged |

### Requirement: The app can finish its work before it is replaced

The template SHALL let the app do work after the user chose to install and restart and before the app quits, and SHALL wait for that work to end. When the user quits the app after the download instead of restarting it, the update is installed without that work; the template SHALL say so, and where work for every quit belongs.

#### Scenario: Work before the restart

- **WHEN** the app gives the template work to finish and the user installs an update
- **THEN** the work has ended before the new version starts

##### Example: one second of work

- **GIVEN** an app whose work takes one second and is written to a log
- **WHEN** an update is installed
- **THEN** the log shows the end of the work before the start of the new version
