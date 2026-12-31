## MODIFIED Requirements

### Requirement: Question catalog

The questions SHALL be defined only in the plugin's question catalog. Each entry SHALL define a key, the platforms it applies to, the value type, the allowed values, and the question text. The catalog SHALL contain `launch_at_login`, which applies to macOS only, `distribution`, which applies to iOS and macOS, and `update_prompt`, which applies to macOS and requires `github-release` in `distribution`.

#### Scenario: iOS-only app

- **WHEN** `check` runs with platforms `iOS`
- **THEN** `launch_at_login` is reported as not applicable and is not counted as undecided

#### Scenario: Question added later

- **WHEN** the catalog gains a question and an existing decision file has no entry for it
- **THEN** `check` reports that question as undecided and keeps the other decisions unchanged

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

## ADDED Requirements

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
