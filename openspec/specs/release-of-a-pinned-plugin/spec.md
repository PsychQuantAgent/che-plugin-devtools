# release-of-a-pinned-plugin Specification

## Purpose

A marketplace that installs released versions, and not its default branch, is published without a moment in which nobody can install the plugin.

## Requirements

### Requirement: A release moves the tag that the marketplace installs

The `.claude-plugin/marketplace.json` at the top of a repository MAY install a plugin from a tag of that repository: the `source` of the entry is a `git-subdir` with the url of this repository, the folder of the plugin, and a `ref` or a `sha`. Users then get that tag, and not the default branch. For such a plugin `plugin-deploy` SHALL set the `version` of the entry to the new version and its `ref` to `<plugin>-v<version>`, and SHALL take a `sha` out.

Before every push `plugin-release-check.sh publish` SHALL compare the entry with the version in the commit that will be pushed. When the version differs from the published one, it SHALL refuse (exit 3) a caller that did not say, with `--with-tag`, that it pushes the tag together with the commit, and SHALL name `plugin-deploy`. `plugin-update` does not push this tag, so it does not publish such a plugin. A caller with `--with-tag` publishes the plugin: it SHALL be refused, also when the version is the published one, while the entry has another version, names another tag, has the `sha` of another version or, when its tag is not on the remote yet, has another folder, and SHALL be told what to set. An entry without `version` has no other version: Claude Code takes the one of `plugin.json`. When `plugin.json` has no version, only what the entry names SHALL be looked up. Otherwise the tag SHALL be printed as `PUSH_WITH_TAG: <tag>`, unless the version is the published one and the remote has its tag.

The entry is the one with the name and the folder of the plugin. When there is none, it is the one of this repository with the folder, of several the one that names the new tag, or else the one of this repository with the name, and none of them when a `path` source, also one that starts at `metadata.pluginRoot`, or an entry that follows a branch has the folder. The tag has the name of the entry. The url is of this repository when its last two parts, `owner/repo`, are those of the remote, whatever stands before them, or when it lists the same branches and tags as the remote: a renamed repository does. `owner/repo` alone is a repository of GitHub, as Claude Code reads it, and SHALL be looked up there. A copy of a repository does so too until one of them changes, so a push that publishes a plugin under another `owner/repo` than that of the remote SHALL be passed with a note that names both addresses, without what stands before the host. When the entry with the name and the folder of the plugin installs from another repository, the push SHALL be passed with a note, because it publishes nothing there, and SHALL be `unknown` (exit 1) when that repository cannot be read. A `path` source, a `git-subdir` without `ref` and `sha`, one of another folder of another repository, a `github` and a `url` source SHALL be treated as before, and so SHALL a `ref` that is a branch of the remote, or the branch that this push makes there: there is nothing to tag.

What is wrong with the pin of a binary SHALL be said before what is wrong with the tag. An address of `marketplace.json` SHALL reach git only as an address, SHALL NOT be read as an option, and SHALL be asked only over the protocols `file`, `git`, `http`, `https` and `ssh` and for a limited time.

#### Scenario: A plugin that is installed from a tag is published

- **WHEN** `plugin-deploy` is about to push
- **THEN** the push goes out only when the entry names the tag of the version in the commit, and both are pushed

##### Example: what may be pushed

- **GIVEN** a published plugin `shell` 1.0.0 whose entry names `shell-v1.0.0`, and a commit to push

| `plugin.json` | `version` of the entry | `source` of the entry | `--with-tag` | Exit | Tag printed |
| ------------- | ---------------------- | --------------------- | ------------ | ---- | ----------- |
| 1.1.0 | 1.1.0 | `ref` `shell-v1.1.0` | yes | 0 | `shell-v1.1.0` |
| 1.1.0 | 1.1.0 | `ref` `shell-v1.1.0` or `shell-v1.0.0` | no | 3, naming `plugin-deploy` | none |
| 1.1.0 | 1.1.0 | `ref` `shell-v1.0.0` | yes | 3 | none |
| 1.1.0 | 1.0.0 | `ref` `shell-v1.1.0` | yes | 3 | none |
| 1.1.0 | 1.1.0 | a `sha`, alone or beside the right `ref` | yes | 3 | none |
| 1.1.0 | 1.1.0 | the right `ref`, and the folder's old path | yes | 3 | none |
| 1.1.0 | 1.1.0 | the same folder of another repository | yes | 0, with a note | none |
| 1.1.0 | 1.1.0 | the same folder of a repository that cannot be read | yes | 1 | none |
| 1.1.0 | 1.1.0 | a path, and a second entry for the folder names `shell-v1.0.0` | no | 0 | none |
| 1.1.0 | 1.1.0 | no `ref` and no `sha` | yes | 0 | none |
| 1.1.0 | 1.1.0 | `ref` `main`, a branch | no | 0 | none |
| 1.1.0, and published so | 1.1.0 | `ref` `shell-v1.0.0` | yes | 3 | none |
| 1.1.0, and published so | 1.0.0 | `ref` `shell-v1.0.0` | no | 0 | none |
| 1.0.0, other files changed | 1.0.0 | `ref` `shell-v1.0.0` | yes | 0 | none |
| 1.1.0 | none | `ref` `shell-v1.1.0` | yes | 0 | `shell-v1.1.0` |
| 1.0.0, other files changed | none | `ref` `shell-v1.0.0` | yes | 0 | none |
| none | 1.0.0 | `ref` `shell-v1.0.0` | yes | 0 | none |

- **AND** the url of this repository counts as https, as ssh, with an alias or a port, through a proxy, as `owner/repo`, and under the old name of a renamed repository
- **AND** a `marketplace.json` that is not JSON, and a remote that cannot be read, are `unknown`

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
### Requirement: No push leaves an entry with a tag that is not there

A push takes every commit of the branch with it, also those of other plugins and those in which only `marketplace.json` changed. So `plugin-release-check.sh publish` SHALL look at every `git-subdir` entry that installs from a `ref` of this repository, whether or not a version changed. An entry with a `sha` is not one of them: Claude Code installs the commit, also when the `ref` beside it does not exist. The entry of the plugin that is published, when it names the tag of the present version and the remote does not have it, SHALL be treated as a release: the tag goes out with the push, and without `--with-tag` the answer is refused. Another entry that this push changes to a `ref` which the remote does not have SHALL be refused (exit 3), naming that plugin. An entry of this repository that this push changes, and whose `ref` or `sha` names a commit without the folder of the entry, SHALL be refused too, and SHALL be a note when that commit is not in the clone: a tag keeps the folder that it was made with, so a renamed folder goes into the entry with the next version. When such an entry is published already, that SHALL be a note. An entry of which a missing `ref` is published already SHALL be a note, since the push makes nothing worse. So SHALL be an entry whose version is not the one of its tag: whoever installs it stays at the older version. An entry that this push changes and that has another address SHALL be looked up there, and SHALL be a note when its `ref` is not there or the address cannot be read. When no entry is of this repository, none of these changed, and the plugin that is published has none of them, the remote SHALL NOT be asked. An entry under the old name of the repository that did not change MAY therefore be passed without a note.

#### Scenario: A commit of another plugin would go along

- **GIVEN** a commit that was not pushed and raises `shell` to 1.1.0, with the entry at `shell-v1.1.0`
- **WHEN** another plugin of the marketplace is published
- **THEN** it is refused until `shell-v1.1.0` is on the remote

##### Example: no push leaves a tag out

| What the push changes | On the remote before | `--with-tag` | Exit | Tag printed |
| --------------------- | -------------------- | ------------ | ---- | ----------- |
| the entry, from a path to `shell-v1.0.0`; the version stays 1.0.0 | the tag | yes | 0 | none |
| the same | no such tag | yes | 0 | `shell-v1.0.0` |
| the same | no such tag | no | 3 | none |
| nothing: the entry is published and its tag is missing | no such tag | yes | 0 | `shell-v1.0.0` |
| the entry, to the tag of another version | no such tag | yes | 3 | none |
| another plugin's entry, to its new tag, also under the old name of the repository | no such tag | yes | 3 | none |
| another plugin's version, and its entry stays at the old tag | the old tag | yes | 0, with a note | none |
| nothing of it: another plugin's entry is published and its tag is missing | no such tag | yes | 0, with a note | none |
| another plugin's entry, to its new tag | the tag | yes | 0 | none |
| another plugin's entry, to a tag with a `sha` beside it | no such tag | yes | 0 | none |
| the entry, to a `ref` that another repository does not have; the version stays | no such tag | yes | 0, with a note | none |
| the folder of the plugin; the version and the entry stay | the tag, with the old folder | yes | 0 | none |
| the folder of the plugin and of the entry; the version stays | the tag, with the old folder | yes | 3 | none |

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

While the entry names a tag that is not on the remote, nobody can install the plugin. `plugin-deploy` SHALL therefore push the commit and the tag in one `git push --atomic`, whatever `harness-devtools.releaseTag` says. `release-tag.sh --with-branch <branch>` SHALL do that push: both arrive or neither does. When it fails, the remote SHALL be asked: a push can arrive and still end with an error, and then it has succeeded. A push that succeeded SHALL NOT be called failed because the remote did not answer afterwards. When the remote answers that it does not have the tag, the one that this run created SHALL be deleted in the local clone, because after a rebase the release is another commit. When it does not answer, the local tag SHALL stay and the message SHALL say that it is not known whether the push arrived. A tag that was there before the run SHALL stay. When the remote has the tag on this commit already, only the branch SHALL be pushed. When the remote or the local clone has the tag on another commit, nothing SHALL be pushed (exit 10), and when only the local clone has it, the message SHALL say how to remove it.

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
| the push arrives and ends with an error | 0 | the commit and the tag on it |
| the push succeeds, and the remote does not answer afterwards | 0 | the commit and the tag on it |
| both are there, and another commit was pushed on top | 0 | unchanged |
| the commit is there, and the remote refuses the tag | 30, and the message says so | unchanged |
| the remote does not answer after the push | 30 | not known, and the local tag of this run stays |
| that commit was amended, and the remote has no tag | 10 | unchanged |

##### Example: the push step of plugin-deploy

- **GIVEN** an empty remote, and a plugin whose entry names the tag of its version
- **WHEN** Step 7 of `plugin-deploy` runs for 1.0.0, and again for 1.1.0, with `releaseTag` not set
- **THEN** each time the commit and the tag are on the remote
- **AND** with a raised version and the old tag name it exits with 3 and pushes nothing
- **AND** when another commit arrived first it exits with 30 and pushes neither, and after a rebase it pushes both
- **AND** for a plugin with a `path` source it pushes the commit and no tag
- **AND** when the folder has another name than the plugin, the tag is the one that the entry names
- **AND** after the first push the branch has an upstream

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
