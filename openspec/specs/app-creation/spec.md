# app-creation Specification

## Purpose

Create an iOS or macOS app project with its required product decisions recorded, and bring existing apps up to the same record.

## Requirements

### Requirement: Create a new app project

`app-create` SHALL collect the app name, bundle identifier and platforms, SHALL generate the project from the project template, and SHALL build it once before reporting success. Supported platform choices are iOS, macOS, and both in one target.

#### Scenario: App for both platforms

- **WHEN** the user chooses iOS and macOS
- **THEN** one application target supports both platforms and a build for each platform succeeds

#### Scenario: XcodeGen is missing

- **WHEN** `xcodegen` is not installed
- **THEN** the skill stops before it writes files and states how to install it

---
### Requirement: Existing files are kept

`app-create` SHALL NOT overwrite an existing file. When the target directory is already an app root, it SHALL skip project generation.

#### Scenario: Run in an existing app

- **WHEN** the target directory already holds an `.xcodeproj` bundle
- **THEN** the project files are unchanged and only undecided questions are asked

---
### Requirement: Ask every applicable question

`app-create` SHALL ask every undecided question that applies to the app's platforms, SHALL give a recommendation with its reason, and SHALL record the user's answer. It SHALL NOT record an answer that the user did not give. Several questions SHALL be asked together in one message.

#### Scenario: macOS menu bar app

- **WHEN** a macOS menu bar app has no `launch_at_login` decision
- **THEN** the skill recommends offering it, asks the user, and records the answer with a reason and a date

---
### Requirement: Add the feature that was chosen

When `launch_at_login` is `true`, `app-create` SHALL add the launch-at-login template to a new project. For an existing project it SHALL state which files it will add and SHALL wait for the user's agreement. When `update_prompt` is `true`, `app-create` SHALL state that `app-upgrade` has to add it before the first release.

No executable check: the requirement is about what a skill's text tells Claude to do; a review reads it.

#### Scenario: Existing app without the feature

- **WHEN** an existing macOS app records `true` and has no login item code
- **THEN** the skill lists the template files and the settings view to change before it edits anything

#### Scenario: New app with an update prompt

- **WHEN** a new Mac app records `true` for `update_prompt`
- **THEN** the report names `app-upgrade` as the next step before the first release

---
### Requirement: Point project instructions to the decisions

`app-create` SHALL add one line to the app's `CLAUDE.md` that names the decision file, SHALL create `CLAUDE.md` when it does not exist, and SHALL NOT add the line twice.

#### Scenario: Second run

- **WHEN** `app-create` runs again in the same app
- **THEN** `CLAUDE.md` still has exactly one line that names the decision file
