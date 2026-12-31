## MODIFIED Requirements

### Requirement: Add the feature that was chosen

When `launch_at_login` is `true`, `app-create` SHALL add the launch-at-login template to a new project. For an existing project it SHALL state which files it will add and SHALL wait for the user's agreement. When `update_prompt` is `true`, `app-create` SHALL state that `app-upgrade` has to add it before the first release.

No executable check: the requirement is about what a skill's text tells Claude to do; a review reads it.

#### Scenario: Existing app without the feature

- **WHEN** an existing macOS app records `true` and has no login item code
- **THEN** the skill lists the template files and the settings view to change before it edits anything

#### Scenario: New app with an update prompt

- **WHEN** a new Mac app records `true` for `update_prompt`
- **THEN** the report names `app-upgrade` as the next step before the first release
