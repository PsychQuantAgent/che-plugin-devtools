# release-of-a-pinned-plugin Specification

## Purpose

A marketplace that installs released versions, and not its default branch, is published without a moment in which nobody can install the plugin.

## Requirements

### Requirement: A release moves the tag that the marketplace installs

A marketplace MAY install a plugin from a tag of its own repository: the `source` of the entry is a `git-subdir` with the url of this repository, the folder of the plugin, and a `ref` or a `sha`. Users then get that tag, and not the default branch. For such a plugin `plugin-deploy` SHALL set the `version` of the entry to the new version and its `ref` to `<plugin>-v<version>`, and SHALL take a `sha` out.

Before every push `plugin-release-check.sh publish` SHALL compare the entry with the version in the commit that will be pushed. When the version differs from the published one, it SHALL refuse (exit 3) an entry that has another version, names another tag, or has a `sha`, and SHALL say what to set. It SHALL also refuse a caller that did not say, with `--with-tag`, that it pushes the tag together with the commit, and SHALL name `plugin-deploy`. `plugin-update` does not push this tag, so it does not publish such a plugin. Otherwise it SHALL print the tag as `PUSH_WITH_TAG: <tag>`. An entry that installs the same folder from another repository SHALL be `unknown` (exit 1). A `path` source, and a `git-subdir` without `ref` and `sha`, SHALL be treated as before.

#### Scenario: A new version of such a plugin is about to be pushed

- **WHEN** the version of the plugin is not the published one
- **THEN** it goes out only when the entry names the tag of that version and the caller pushes both

##### Example: what may be pushed

- **GIVEN** a published plugin `shell` 1.0.0 whose entry names `shell-v1.0.0`, and a commit to push

| `plugin.json` | `version` of the entry | `source` of the entry | `--with-tag` | Exit | Tag printed |
| ------------- | ---------------------- | --------------------- | ------------ | ---- | ----------- |
| 1.1.0 | 1.1.0 | `ref` `shell-v1.1.0` | yes | 0 | `shell-v1.1.0` |
| 1.1.0 | 1.1.0 | `ref` `shell-v1.1.0` | no | 3 | none |
| 1.1.0 | 1.1.0 | `ref` `shell-v1.0.0` | yes | 3 | none |
| 1.1.0 | 1.0.0 | `ref` `shell-v1.1.0` | yes | 3 | none |
| 1.1.0 | 1.1.0 | a `sha`, alone or beside the right `ref` | yes | 3 | none |
| 1.1.0 | 1.1.0 | the same folder of another repository | yes | 1 | none |
| 1.1.0 | 1.1.0 | no `ref` and no `sha` | yes | 0 | none |
| 1.0.0, other files changed | 1.0.0 | `ref` `shell-v1.0.0` | yes | 0 | none |

- **AND** the url of this repository counts in every spelling: https, ssh, and `owner/repo`
- **AND** a `marketplace.json` that cannot be read is `unknown`

<!-- @trace
source: idd-135-release-pinned-plugin
updated: 2027-01-02
code:
  - plugins/harness-devtools/scripts/plugin-release-check.sh
  - plugins/harness-devtools/scripts/release-tag.sh
  - plugins/harness-devtools/skills/plugin-deploy/SKILL.md
  - plugins/harness-devtools/README.md
  - plugins/harness-devtools/CHANGELOG.md
tests:
  - plugins/harness-devtools/scripts/test-plugin-release-check.sh
  - plugins/harness-devtools/scripts/test-release-tag.sh
  - plugins/harness-devtools/scripts/test-deploy-tag-fences.sh
-->

---
### Requirement: The commit and its tag arrive together

While the entry names a tag that is not on the remote, nobody can install the plugin. `plugin-deploy` SHALL therefore push the commit and the tag in one `git push --atomic`, whatever `harness-devtools.releaseTag` says. `release-tag.sh --with-branch <branch>` SHALL do that push: both arrive or neither does. When it fails, the tag that this run created SHALL be deleted in the local clone, unless the remote has it, because after a rebase the release is another commit. A tag that was there before the run SHALL stay. When the remote has the tag on this commit already, only the branch SHALL be pushed. When the remote has the tag on another commit, nothing SHALL be pushed (exit 10).

#### Scenario: Somebody else's commit arrived first

- **WHEN** the remote refuses the branch
- **THEN** the tag is not on the remote either, and the same command works after a rebase

##### Example: both or neither

| State before the push | Exit | On the remote afterwards |
| --------------------- | ---- | ------------------------ |
| the branch can be pushed, and no tag of this name exists | 0 | the commit and the tag on it |
| the same command again | 0 | unchanged |
| the remote's branch has another new commit | 30 | neither, and the local tag of this run is gone |
| after a rebase onto that commit | 0 | the rebased commit and the tag on it |
| the version was released from an earlier commit | 10 | unchanged |
| the remote's branch has another new commit, and the local tag was there before | 30 | neither, and the local tag stays |
| the tag is on the remote, and the branch is behind | 0 | the branch at the commit of the tag |

##### Example: the push step of plugin-deploy

- **GIVEN** an empty remote, and a plugin whose entry names the tag of its version
- **WHEN** Step 7 of `plugin-deploy` runs for 1.0.0, and again for 1.1.0, with `releaseTag` not set
- **THEN** each time the commit and the tag are on the remote
- **AND** with a raised version and the old tag name it exits with 3 and pushes nothing
- **AND** when another commit arrived first it exits with 30 and pushes neither, and after a rebase it pushes both
- **AND** for a plugin with a `path` source it pushes the commit and no tag
- **AND** when the folder has another name than the plugin, the tag is the one that the entry names

<!-- @trace
source: idd-135-release-pinned-plugin
updated: 2027-01-02
code:
  - plugins/harness-devtools/scripts/plugin-release-check.sh
  - plugins/harness-devtools/scripts/release-tag.sh
  - plugins/harness-devtools/skills/plugin-deploy/SKILL.md
  - plugins/harness-devtools/README.md
  - plugins/harness-devtools/CHANGELOG.md
tests:
  - plugins/harness-devtools/scripts/test-plugin-release-check.sh
  - plugins/harness-devtools/scripts/test-release-tag.sh
  - plugins/harness-devtools/scripts/test-deploy-tag-fences.sh
-->
