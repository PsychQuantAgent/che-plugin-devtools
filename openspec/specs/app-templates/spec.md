# app-templates Specification

## Purpose

Provide reviewed starting files that app-* skills copy into an app, so that common features behave the same way in every project.

## Requirements

### Requirement: Template layout

Each template SHALL live in its own directory under the plugin's app template directory and SHALL include a README that states when to use it, which files to copy, what to adapt, and how to check the result. A catalog question that needs code SHALL name its template directory, and that directory SHALL exist.

#### Scenario: Catalog names a missing template

- **WHEN** the template test runs and a catalog entry names a directory that does not exist
- **THEN** the test fails and names the catalog key

---
### Requirement: Templates are safe to publish

Template files SHALL NOT contain absolute local paths, team identifiers, account names, credentials, or a real app's bundle identifier.

#### Scenario: Team identifier left in a template

- **WHEN** the template test runs and a template file contains a ten-character team identifier assignment
- **THEN** the test fails and names the file

---
### Requirement: Launch at login is off until the user turns it on

The launch-at-login template SHALL provide a settings toggle and SHALL NOT register the app without a user action.

#### Scenario: First launch

- **WHEN** an app that uses the template starts for the first time
- **THEN** no login item is registered and the toggle is off

---
### Requirement: Launch at login reflects the system state

The template SHALL use the `SMAppService.mainApp` status as the only source of the toggle state, SHALL NOT store a separate preference, and SHALL read the status again when the app becomes active.

#### Scenario: Turned off in System Settings

- **WHEN** the user turns the login item off in System Settings and returns to the app
- **THEN** the toggle shows off

---
### Requirement: Launch at login handles approval and location

When the status requires approval, the template SHALL offer a button that opens the Login Items settings. The toggle SHALL be enabled only when the app runs from an Applications folder. A failed registration SHALL show the error and SHALL leave the toggle at the system state.

#### Scenario: App runs from Downloads

- **WHEN** the app runs from the Downloads folder
- **THEN** the toggle is disabled and the text tells the user to move the app to the Applications folder

---
### Requirement: Templates compile

The launch-at-login template SHALL type-check for macOS 14 without project-specific code. The update-prompt template SHALL build in a sandboxed app with the current release of Sparkle.

#### Scenario: Type check

- **WHEN** the template test type-checks the template sources with a macOS 14 target
- **THEN** the check reports no error

---
### Requirement: An update is installed only after a click

The update-prompt template SHALL look for a new version at most once a day by itself, SHALL ask before it installs one, and SHALL NOT offer to install updates without asking. It SHALL work in an app that has the app sandbox. The version to use for Sparkle SHALL be looked up when the template is added.

#### Scenario: Settings of the template

- **WHEN** the template's Info.plist is read
- **THEN** automatic checks are on, and automatic installation is neither on nor offered

##### Example: the keys

- **GIVEN** the Info.plist of the template
- **WHEN** its update settings are read
- **THEN** `SUEnableAutomaticChecks` is true, `SUAllowsAutomaticUpdates` is false, `SUAutomaticallyUpdate` is absent, and `SUScheduledCheckInterval` is absent or at least 86400

---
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

---
### Requirement: The app can finish its work before it is replaced

The template SHALL let the app do work after the user chose to install and restart and before the app quits, and SHALL wait for that work to end. When the user quits the app after the download instead of restarting it, the update is installed without that work; the template SHALL say so, and where work for every quit belongs.

#### Scenario: Work before the restart

- **WHEN** the app gives the template work to finish and the user installs an update
- **THEN** the work has ended before the new version starts

##### Example: one second of work

- **GIVEN** an app whose work takes one second and is written to a log
- **WHEN** an update is installed
- **THEN** the log shows the end of the work before the start of the new version
