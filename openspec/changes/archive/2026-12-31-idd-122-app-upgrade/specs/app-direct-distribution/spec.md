## ADDED Requirements

### Requirement: Publish the update feed with the release

For an app that uses the update-prompt template, `app-deploy` SHALL create the signed feed from the archive that is released, SHALL publish it so that the address in the app reaches it, and SHALL read it back from that address after the release. It SHALL check that the build number is higher than that of the previous release. It SHALL check that the new app satisfies the designated requirement of the previous one, because the updater trusts the update key alone and would accept an app with another signing identity. When the feed is missing or cannot be read back, the release SHALL NOT be reported as complete.

No executable check: publishing needs a real release; the feed itself is made and used by the test of the template.

#### Scenario: Build number was not raised

- **WHEN** the new version has the same build number as the previous release
- **THEN** the skill stops before the release and says that installed apps would not see it

#### Scenario: Signing identity changed

- **WHEN** the new app does not satisfy the designated requirement of the previous release
- **THEN** the skill stops before the release and says that system permissions would be lost

#### Scenario: Feed is not reachable

- **WHEN** the address in the app does not return the new feed after the release
- **THEN** the skill reports that installed apps do not see the new version yet
