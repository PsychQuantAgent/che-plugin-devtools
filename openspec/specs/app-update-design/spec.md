# app-update-design Specification

## Purpose

Give every Mac app that people download by themselves a way to receive its next version, decided once and tested before the first release.

## Requirements

### Requirement: Propose an update process

`app-upgrade` SHALL read how the app is released, whether it already has an update mechanism, and what must not be interrupted. When the app has none, it SHALL propose one with a recommendation and a reason, SHALL ask the user once, and SHALL record the answer in the decision file. The recommendation for an app that is released on GitHub SHALL be a prompt that installs after one click. It SHALL NOT recommend installing in the background. When `app-update` finds no update mechanism, it SHALL name `app-upgrade`.

No executable check: the requirement is about what a skill's text tells Claude to do; a review reads it.

#### Scenario: App without an update mechanism

- **WHEN** a Mac app is released on GitHub and has no decision about updates
- **THEN** the skill recommends the prompt, states what the user takes on with it, and asks before it changes the project

#### Scenario: Another program updates the app

- **WHEN** a plugin, Homebrew or an installer package puts the app in place
- **THEN** the skill keeps that way and records who updates the app

#### Scenario: App from the App Store

- **WHEN** the app is distributed only through TestFlight or the App Store
- **THEN** the skill states that Apple updates it and adds nothing

---
### Requirement: The signing key belongs to the user

`app-upgrade` SHALL ask before it creates a key for signing updates, SHALL use an existing key when there is one, SHALL NOT print, copy or store the private key, and SHALL tell the user to keep a backup and what happens when it is lost.

No executable check: the requirement is about what a skill's text tells Claude to do; a review reads it.

#### Scenario: No key yet

- **WHEN** the user has no key for signing updates
- **THEN** the skill asks before it creates one in the keychain

---
### Requirement: Try the update before the first release

Before it reports the update process as working, `app-upgrade` SHALL update an older build of the app to a newer one from a test folder, and SHALL try at least one update that must be refused and check that the older build still opens. What was not tried SHALL be reported as not tried. An app that has background services or system permissions SHALL have them checked after the update.

No executable check: the requirement is about what a skill's text tells Claude to do; the template itself is tested under `app-templates`.

#### Scenario: Only the good case was tried

- **WHEN** no refused update was tried
- **THEN** the report says so and does not call the process tested
