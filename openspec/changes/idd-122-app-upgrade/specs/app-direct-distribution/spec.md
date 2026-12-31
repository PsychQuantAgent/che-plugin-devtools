## ADDED Requirements

### Requirement: Publish the update feed with the release

For an app that uses the update-prompt template, `app-deploy` SHALL create the signed feed from the archive that is released, SHALL publish it so that the address in the app reaches it, and SHALL read it back from that address after the release. It SHALL check that the build number is higher than that of the previous release. When the feed is missing or cannot be read back, the release SHALL NOT be reported as complete.

No executable check: publishing needs a real release; the feed itself is made and used by the test of the template.

#### Scenario: Build number was not raised

- **WHEN** the new version has the same build number as the previous release
- **THEN** the skill stops before the release and says that installed apps would not see it

#### Scenario: Feed is not reachable

- **WHEN** the address in the app does not return the new feed after the release
- **THEN** the skill reports that installed apps do not see the new version yet
