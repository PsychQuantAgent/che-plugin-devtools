# app-decisions Specification

## Purpose

Record, per app, the product decisions that cannot be derived from the Xcode project, so that each question is asked once and every app-* skill reads the same answer.

## Requirements

### Requirement: Decision file location

The decision file SHALL be named `app-decisions.json` and SHALL be stored in the app root. The app root is a directory that contains `project.yml` or an `.xcodeproj` bundle, or, when the search finds neither, a directory that contains `Package.swift`. When more than one app root is found, the tool SHALL list them and SHALL NOT choose one.

#### Scenario: Repository with two apps

- **WHEN** `find` runs from a repository root that is not an app root and holds two app roots below it
- **THEN** both directories are printed and the exit code is 3

---
### Requirement: Question catalog

The questions SHALL be defined only in the plugin's question catalog. Each entry SHALL define a key, the platforms it applies to, the value type, the allowed values, and the question text. The catalog SHALL contain `launch_at_login`, which applies to macOS only, `distribution`, which applies to iOS and macOS, and `update_prompt`, which applies to macOS and requires `github-release` in `distribution`.

#### Scenario: iOS-only app

- **WHEN** `check` runs with platforms `iOS`
- **THEN** `launch_at_login` is reported as not applicable and is not counted as undecided

#### Scenario: Question added later

- **WHEN** the catalog gains a question and an existing decision file has no entry for it
- **THEN** `check` reports that question as undecided and keeps the other decisions unchanged

---
### Requirement: Decision states

The tool SHALL distinguish a decided, an undecided, and a not-applicable question. A missing file or missing key SHALL mean undecided. A value of `false` or an empty array SHALL mean decided.

#### Scenario: Status of launch_at_login on macOS

- **WHEN** `check` runs with platforms `macOS`
- **THEN** the reported status follows the table

##### Example: file content and status

| File content | Status | Exit code when `distribution` is decided |
|---|---|---|
| no file | undecided | 1 |
| no `launch_at_login` key | undecided | 1 |
| `value` is `false` with a reason and a date | decided | 0 |
| `value` is `true` with a reason and a date | decided | 0 |

---
### Requirement: Invalid files are never overwritten

When the decision file cannot be read, is not a JSON object, or has a known key with an invalid entry, every command SHALL stop with exit code 4, SHALL name the problem, and SHALL leave the file unchanged.

#### Scenario: Broken JSON

- **WHEN** `set` runs and the existing file is truncated JSON
- **THEN** the exit code is 4 and the file bytes are unchanged

---
### Requirement: Writing a decision

`set` SHALL validate the key, the value and a non-blank reason against the catalog, SHALL record the current date, SHALL write atomically, and SHALL preserve every other key, including unknown keys. It SHALL reject `github-release` when the platforms do not include macOS.

#### Scenario: Unknown key is preserved

- **WHEN** the file holds an unknown key and `set` writes `launch_at_login`
- **THEN** the unknown key and its value are still present

#### Scenario: iOS app with a GitHub release

- **WHEN** `set` writes `["github-release"]` to `distribution` with platforms `iOS`
- **THEN** the exit code is 2 and no file is written

---
### Requirement: Decisions match the code

`verify` SHALL compare the `launch_at_login` and `update_prompt` decisions with the Swift sources of the app root and SHALL stop with exit code 5 when they disagree. It SHALL NOT modify source files. A question that is not applicable SHALL NOT be compared.

#### Scenario: Decided but not implemented

- **WHEN** `launch_at_login` is `true` and no source refers to a login item service outside comments
- **THEN** the exit code is 5 and the output states that the feature is missing

#### Scenario: Declined but implemented

- **WHEN** `launch_at_login` is `false` and a source registers `SMAppService.mainApp`
- **THEN** the exit code is 5 and the output names the file

#### Scenario: Update prompt decided but missing

- **WHEN** an app that is released on GitHub has decided for an update prompt
- **THEN** a release does not go out before the code is there

##### Example: no updater in the sources

- **GIVEN** `distribution` is `["github-release"]`, `update_prompt` is `true`, and no source refers to `SPUUpdater`
- **WHEN** `verify` runs with platforms `macOS`
- **THEN** the exit code is 5 and the output names `update_prompt` and the template `update-prompt`

---
### Requirement: No derived values or secrets

The decision file SHALL NOT hold values that the Xcode project defines, such as the version, bundle identifier or platforms, and SHALL NOT hold credentials. `set` SHALL reject any key that is not in the catalog.

#### Scenario: Attempt to store a version

- **WHEN** `set` runs with key `version`
- **THEN** the exit code is 2 and no file is written

---
### Requirement: Project information comes from Xcode

The project information tool SHALL read the bundle identifier, version, build number, platforms and product name from the Xcode build settings and SHALL print them as JSON. It SHALL stop and list the schemes when more than one scheme exists and none was given.

#### Scenario: Missing version

- **WHEN** the build settings have no marketing version
- **THEN** the tool exits with code 4 and names the missing value

---
### Requirement: A question can depend on another answer

The catalog SHALL accept an entry that names a list question and one of its values in `requires`. While that list question is undecided, the entry SHALL be reported as undecided and SHALL state what it requires. When that question is decided without the value, the entry SHALL be reported as not applicable and `set` SHALL refuse it with exit code 2. A recorded answer that does not apply SHALL be kept in the file. A catalog SHALL be refused with exit code 2 when `requires` names no list question or no value of it, a question or value for fewer platforms, or a question that has `requires` itself.

#### Scenario: The answer to distribution decides

- **WHEN** `check` runs with platforms `macOS`
- **THEN** the status of `update_prompt` follows the table

##### Example: distribution and update_prompt

| `distribution` | Status of `update_prompt` without an answer |
|---|---|
| not decided | undecided, with `requires` in the output |
| `["github-release"]` | undecided |
| `["testflight", "github-release"]` | undecided |
| `["testflight"]` | not_applicable |
| `[]` | not_applicable |
