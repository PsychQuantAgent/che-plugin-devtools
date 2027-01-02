#!/usr/bin/env bash
# Tests of plugin-release-check.sh (#108). Own git repositories and a gh stand-in; no network.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); H="$HERE/plugin-release-check.sh"; T=$(cd "$(mktemp -d)" && pwd -P); trap 'rm -rf "$T"' EXIT
PASS=0; FAIL=0
ok() { PASS=$((PASS+1)); echo "  ✓ $1"; }
bad() { FAIL=$((FAIL+1)); echo "  ✗ $1"; [ -z "${2:-}" ] || printf '%s\n' "$2" | sed 's/^/      /'; }
run() { OUT=$(bash "$H" "$@" 2>&1); RC=$?; }
want() { if [ "$RC" = "$2" ] && printf '%s' "$OUT" | grep -qF -- "$3"; then ok "$1"; else bad "$1 (exit $RC, wanted $2 and: $3)" "$OUT"; fi; }

cat > "$T/gh" <<'G'
#!/usr/bin/env bash
case "$3 $*" in *3.3.3*isDraft*) echo "error: a draft" >&2; exit 1 ;; esac
case "$3" in *9.9.9) exit 1 ;; v2.5.0) echo OtherFile ;; *) echo ToolMCP ;; esac
G
chmod 755 "$T/gh"; export PBM_GH="$T/gh" PBM_TEST=1 PBM_TEST_ROOT="$T"; mkdir "$T/here"; cd "$T/here" || exit 1
export HOME="$T/home"; mkdir "$T/home"
G() { git -C "$T/mp" -c user.name=t -c user.email=t@example.invalid "$@"; }
manifest() { printf '{\n  "name": "tool",\n  "version": "%s",\n  "binary_version": "%s"\n}\n' "$1" "$2" > "$T/mp/plugins/tool/.claude-plugin/plugin.json"; }
mkdir -p "$T/mp/.claude-plugin" "$T/mp/plugins/tool/.claude-plugin" "$T/mp/plugins/tool/bin" "$T/mp/plugins/shell/.claude-plugin"
printf '{"name":"fx-mp","plugins":[{"name":"tool","source":"./plugins/tool"},{"name":"shell","source":"./plugins/shell"}]}\n' > "$T/mp/.claude-plugin/marketplace.json"
printf '{"name":"shell","version":"1.0.0"}\n' > "$T/mp/plugins/shell/.claude-plugin/plugin.json"
cat > "$T/mp/plugins/tool/bin/tool-wrapper.sh" <<'W'
#!/usr/bin/env bash
REPO="o/tool"
RELEASE_ASSET="ToolMCP"
PLUGIN_JSON="${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json"
DESIRED_VERSION=$(grep -oE '"binary_version"[[:space:]]*:[[:space:]]*"[^"]+"' "$PLUGIN_JSON" | head -1 | sed -E 's/.*"([^"]+)"$/\1/')
curl -fsSL "https://github.com/$REPO/releases/download/v$DESIRED_VERSION/$RELEASE_ASSET" -o "$HOME/bin/ToolMCP"
W
manifest 1.4.0 2.0.0
git init -q -b main "$T/mp"; G add -A; G commit -qm base; G branch published
P="$T/mp/plugins/tool"

# publish answers for the commit that a push sends, so every state here is committed. `state` starts from the published one.
state() { G reset -q --hard published; [ $# = 0 ] || manifest "$@"; G add -A; G commit -q --allow-empty -m state; }
commit() { G add -A; G commit -q --allow-empty -m "$1"; }

# spec-example: plugin-version-with-binary-pin / pin and version
echo "== publish"
state;             run publish --plugin-dir "$P" --base published; want "nothing changed" 0 "the pin is v2.0.0, as published"
want "…and that the published numbers differ is said" 0 "the next release gives both one number"
state 2.0.0 2.1.0; run publish --plugin-dir "$P" --base published; want "the pin rose above the version: refused" 3 "PUBLISH: refused"
want "…and the number to set is named" 3 'Set "version" in .claude-plugin/plugin.json to 2.1.0'
state 1.4.0 2.1.0; run publish --plugin-dir "$P" --base published; want "the pin rose and the version did not: refused" 3 "did not rise"
# spec-example: plugin-version-with-binary-pin / the raised version is not committed
manifest 2.1.0 2.1.0
run publish --plugin-dir "$P" --base published;  want "the raised version is only in the working tree: refused" 3 "did not rise"
want "…and the uncommitted change is named" 3 "not committed"
state 1.4.1 2.1.0; run publish --plugin-dir "$P" --base published; want "both rose, to different numbers: refused" 3 "the same version"
state 2.1.0 2.1.0; run publish --plugin-dir "$P" --base published; want "both rose to one number" 0 "pin 2.0.0 → v2.1.0, plugin version 1.4.0 → 2.1.0"
manifest 9.9.9 9.9.9
run publish --plugin-dir "$P" --base published;  want "a later change that is not committed does not count" 0 "→ v2.1.0"
state 1.3.0 2.1.0; run publish --plugin-dir "$P" --base published; want "the version went down: refused" 3 "did not rise"
state 9.9.9 9.9.9; run publish --plugin-dir "$P" --base published; want "the pin names a release that does not exist: refused" 3 "publish the binary first"
state 2.5.0 2.5.0; run publish --plugin-dir "$P" --base published; want "the release lacks the file: refused" 3 "has no file named ToolMCP"
state 2.0.1 1.9.0; run publish --plugin-dir "$P" --base published; want "going back to an older binary under a higher plugin version: refused, the old code is released under a new number" 3 "the same version"
state 1.5.0 2.0.0; run publish --plugin-dir "$P" --base published; want "the version rose and is still not the number of the binary: refused" 3 "to 2.0.0"
state 2.0.1 2.0.0; run publish --plugin-dir "$P" --base published; want "a change to the plugin alone, same pin: refused" 3 "the same version"
want "…and the way out is named" 3 "also when only the plugin changed"
state 2.0.0 2.0.0; run publish --plugin-dir "$P" --base published; want "the version moves up to the binary that is there" 0 "plugin version 1.4.0 → 2.0.0"
state; echo x > "$P/skill.md"; commit text; run publish --plugin-dir "$P" --base published; want "a changed file and no new number: it passes, and that nobody gets it is said" 0 "installed plugins do not get this change"
run publish --plugin-dir "$T/mp/plugins/shell" --base published; want "a plugin without a binary" 0 "pins no binary"
run publish --plugin-dir "$P";                   want "no upstream and no --base: unknown, not a pass" 1 "has no upstream"
run publish --plugin-dir "$P" --base nowhere;    want "an unknown base: unknown" 1 "is not a commit here"
UP=$(printf '%s' "$P" | tr '[:lower:]' '[:upper:]')
if [ -d "$UP" ]; then state 1.4.0 2.1.0; run publish --plugin-dir "$UP" --base published; want "the folder is written in other letters: the published plugin is still found" 3 "did not rise"; fi

echo "== a plugin that the marketplace installs from a tag of this repository (#135)"
# macOS has Python 3.9, which refuses an f-string with its own quote, a backslash or a comment inside the braces. A newer one takes them
OUT=$(python3 -I - "$H" <<'PY'
import io, re, sys, tokenize
if sys.version_info < (3, 12): sys.exit()   # this one refuses them itself, and the cases below fail
for block in re.findall(r"<<'PY'\n(.*?)\nPY\n", open(sys.argv[1], encoding="utf-8").read(), re.S):
    open_ = []
    for t in tokenize.generate_tokens(io.StringIO(block).readline):
        kind = tokenize.tok_name[t.type]
        quote = re.sub("^[A-Za-z]*", "", t.string) if kind in ("FSTRING_START", "STRING") else ""
        if open_ and (quote[:1] == open_[-1][:1] != "" or quote and "\\" in t.string): print(f"{t.start[0]}: {t.line.strip()[:160]}")
        if kind == "FSTRING_START": open_.append(quote)
        if kind == "FSTRING_END": open_.pop()
PY
); RC=$?
if [ "$RC$OUT" = 0 ]; then ok "the program is written for Python 3.9 too"; else bad "the program does not run on Python 3.9" "$OUT"; fi
# spec-example: release-of-a-pinned-plugin / what may be pushed
SRV="$T/srv/o/mp.git"; mkdir -p "$T/srv/new"; git init -q --bare -b main "$SRV"; ln -s "$SRV" "$T/srv/new/renamed.git"   # a folder in the place of GitHub
git init -q --bare -b main "$T/srv/o/fork.git"; mkdir "$T/srv/x"; ln -s "$T/srv/o/fork.git" "$T/srv/x/mp.git"   # another owner's repository of the same name
git init -q --bare -b main "$T/srv/o/empty.git"; git init -q --bare -b main "$T/srv/x/empty.git"
G remote add origin "$SRV"
SHELL_JSON="$T/mp/plugins/shell/.claude-plugin/plugin.json"; SHA=0123456789012345678901234567890123456789
MINE=https://github.com/o/mp.git
source_at() { printf '{"source":"git-subdir","url":"%s","path":"%s"%s}' "$1" "$2" "$3"; }
# market <source of tool> <version and source of shell> → marketplace.json
market() { printf '{"name":"fx-mp","plugins":[{"name":"tool","source":%s},{"name":"%s",%s}]}\n' "$1" "${3:-shell}" "$2" > "$T/mp/.claude-plugin/marketplace.json"; }
# entry <version in plugin.json> <version of the entry> <rest of the source> [url] [path] → one commit
entry() {
  printf '{"name":"shell","version":"%s"}\n' "$1" > "$SHELL_JSON"
  market '"./plugins/tool"' "\"version\":\"$2\",\"source\":$(source_at "${4:-$MINE}" "${5:-plugins/shell}" "$3")"; commit entry
}
pinned() { run publish --plugin-dir "$T/mp/plugins/shell" --base "$1" ${2:+"$2"}; }
no_tag_line() { case "$OUT" in *PUSH_WITH_TAG*) bad "$1" "$OUT" ;; *) ok "$1" ;; esac; }
state; entry 1.0.0 1.0.0 ',"ref":"shell-v1.0.0"'; G branch -f tagged; G tag -f shell-v1.0.0 >/dev/null; G push -q origin main shell-v1.0.0
G push -q "$T/srv/o/fork.git" main
entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"'; pinned tagged --with-tag; want "the version and the tag name rose: it may go out" 0 "PUBLISH: ok"
want "…with its tag" 0 "PUSH_WITH_TAG: shell-v1.1.0"
pinned tagged;                             want "the caller pushes no tag: refused" 3 "/harness-devtools:plugin-deploy"
entry 1.1.0 1.1.0 ',"ref":"shell-v1.0.0"'; pinned tagged --with-tag; want "the tag name stayed behind: refused" 3 'set "source.ref" to shell-v1.1.0'
pinned tagged;                             want "…and a caller that pushes no tag hears where to go, not what to edit" 3 "Publish it with /harness-devtools:plugin-deploy"
entry 1.1.0 1.0.0 ',"ref":"shell-v1.1.0"'; pinned tagged --with-tag; want "the version of the entry stayed behind: refused" 3 'as 1.0.0. In the entry of shell set "version" to 1.1.0'
entry 1.1.0 1.0.0 ',"ref":"shell-v1.0.0"'; pinned tagged --with-tag; want "both stayed behind: both are named" 3 'set "version" to 1.1.0 and "source.ref" to shell-v1.1.0'
entry 1.1.0 1.1.0 ",\"sha\":\"$SHA\"";   pinned tagged --with-tag; want "the entry names a commit: refused" 3 'take "sha" out'
entry 1.1.0 1.1.0 ",\"ref\":\"shell-v1.1.0\",\"sha\":\"$SHA\""; pinned tagged --with-tag; want "…also beside the tag" 3 'In the entry of shell take "sha" out'
for url in git@github.com:o/mp.git O/MP github.com:o/mp git@github-work:o/mp.git ssh://git@ssh.github.com:443/o/mp.git https://proxy.example.invalid/git/o/mp "$T/srv/new/renamed.git"; do
  entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"' "$url"; pinned tagged --with-tag; want "the same repository as ${url#"$T"}" 0 "PUSH_WITH_TAG: shell-v1.1.0"
done
want "the last one has another name: that is said, since a copy looks the same" 0 "If one is a copy of the other, this push does not reach who installs shell"
G remote set-url origin "file://user:secret@localhost$SRV"; G config "url.$SRV.insteadOf" "file://user:secret@localhost$SRV"; pinned tagged --with-tag; case "$OUT" in *secret*) bad "the note shows what stands before the host" "$OUT" ;; *) ok "…without what stands before the host" ;; esac
G config --remove-section "url.$SRV"; G remote set-url origin "$SRV"
entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"' "$T/srv/o/fork.git"; pinned tagged --with-tag; want "the entry installs from another repository: the push goes out, and that it publishes nothing there is said" 0 "another repository than origin"
want "…it may" 0 "PUBLISH: ok"; no_tag_line "…no tag"
entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"' "$T/srv/x/mp.git"; pinned tagged --with-tag; want "…also when it has the same name under another owner" 0 "another repository than origin"; no_tag_line "…no tag"
entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"' "$T/srv/o/gone.git"; pinned tagged --with-tag; want "the other address cannot be read: unknown" 1 "is it this repository?"
SECONDS=0
for url in "--upload-pack=touch $T/ran;git-upload-pack" --exit-code "ext::touch $T/ran" fd::0 " "; do
  entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"' "$url"; pinned tagged --with-tag; want "an address that is none ('${url%% *}'): unknown" 1 "is it this repository?"
done
if [ -e "$T/ran" ]; then bad "an address of marketplace.json ran a command"; else ok "…and no address ran a command"; fi
if [ "$SECONDS" -gt 40 ]; then bad "an address of marketplace.json made the check wait ($SECONDS s)"; else ok "…and none made the check wait"; fi
G remote set-url origin "$T/srv/o/empty.git"; entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"' "$T/srv/x/empty.git"; pinned none --with-tag; want "two empty repositories are not one" 0 "another repository than origin"; no_tag_line "…no tag"; G remote set-url origin "$SRV"
G reset -q --hard tagged; echo x > "$T/mp/plugins/shell/skill.md"; commit text; pinned tagged --with-tag; want "no new version: it may go out" 0 "PUBLISH: ok"; no_tag_line "…without a tag"
entry 1.1.0 1.1.0 '';                      pinned tagged --with-tag; want "a source without ref and sha follows the default branch: as a path" 0 "PUBLISH: ok"; no_tag_line "…no tag"
entry 1.1.0 1.1.0 ',"ref":"main"';         pinned tagged;            want "the ref is a branch: nothing to tag" 0 "PUBLISH: ok"; no_tag_line "…no tag"
entry 1.1.0 1.1.0 ",\"ref\":\"main\",\"sha\":\"$SHA\""; pinned tagged --with-tag; want "…with a commit beside it: refused" 3 'take "sha" out'
entry 1.1.0 1.1.0 ',"ref":"v9"' "$T/srv/o/gone.git" plugin; G update-ref refs/heads/foreign HEAD; pinned foreign --with-tag; want "the entry installs another folder of a repository of its own: nobody is asked" 0 "PUBLISH: ok"; no_tag_line "…no tag"; case "$OUT" in *note*) bad "…and nothing is said" "$OUT" ;; *) ok "…and nothing is said" ;; esac
entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"'; pinned none --with-tag; want "the first push of a new marketplace" 0 "PUSH_WITH_TAG: shell-v1.1.0"
G remote set-url origin "$T/srv/o/empty.git"; entry 1.1.0 1.1.0 ',"ref":"main"' "$T/srv/o/empty.git"; pinned none --with-tag; want "the first push makes the branch that the entry names" 0 "PUBLISH: ok"; no_tag_line "…no tag"
run publish --plugin-dir "$P" --base tagged; want "…also in the entry of another plugin" 0 "PUBLISH: ok"
entry 1.1.0 1.1.0 ',"ref":"trunk"' "$T/srv/o/empty.git"; pinned none --with-tag; want "…and no other branch" 3 'set "source.ref" to shell-v1.1.0'; G remote set-url origin "$SRV"
entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"' "$MINE" plugins/old; pinned tagged --with-tag; want "the folder was renamed and the entry was not: refused" 3 '"source.path" to plugins/shell'
entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"' "$T/srv/new/renamed.git" plugins/old; pinned tagged --with-tag; want "…also under the old name of the repository" 3 'In the entry of shell set "source.path" to plugins/shell'
entry 1.1.0 1.0.0 ',"ref":"shell-v1.0.0"' "$T/srv/new/renamed.git" plugins/old; pinned tagged --with-tag; want "…and with the old tag and version" 3 'set "version" to 1.1.0 and "source.ref" to shell-v1.1.0 and "source.path" to plugins/shell'
# the folder was renamed and the version is the published one: its tag has the old folder
G reset -q --hard tagged; G mv plugins/shell plugins/clam; G commit -qm moved
moved() { run publish --plugin-dir "$T/mp/plugins/clam" --base tagged ${1:+"$1"}; }
moved --with-tag; want "the folder was renamed in the same version: the entry keeps the old one" 0 "PUBLISH: ok"; no_tag_line "…no tag"
market '"./plugins/tool"' "\"version\":\"1.0.0\",\"source\":$(source_at "$MINE" plugins/clam ',"ref":"shell-v1.0.0"')"; commit movedentry
moved --with-tag; want "…and the new one is refused, since the tag does not have it" 3 "from the folder plugins/clam of shell-v1.0.0, which does not have it"
moved;            want "…also when the caller pushes no tag" 3 "goes into the entry with the next version"
run publish --plugin-dir "$P" --base tagged; want "…and when another plugin is published" 3 "after this push nobody could install shell"
market '"./plugins/tool"' "\"version\":\"1.0.0\",\"source\":$(source_at "$MINE" plugins/clam ",\"sha\":\"$(G rev-parse tagged)\"")"; commit movedsha
moved;            want "…and when it names the commit" 3 "which does not have it"
out_() { run publish --plugin-dir "$T/mp/plugins/clam" --base HEAD; }
market '"./plugins/tool"' "\"version\":\"1.0.0\",\"source\":$(source_at "$MINE" plugins/clam ',"ref":"shell-v1.0.0"')"; commit movedout
out_;             want "…and when that is published already, it is said" 0 "nobody can install shell. Set \"source.path\" to the folder that it has"
git clone -q --depth 2 --no-tags "file://$T/mp" "$T/shallow" 2>/dev/null; git -C "$T/shallow" remote set-url origin "$SRV"
run publish --plugin-dir "$T/shallow/plugins/clam" --base HEAD~1; want "…and a clone without the commit of the tag says that it did not look" 0 "so it was not checked whether it has the folder"; rm -rf "$T/shallow"
market '"./plugins/tool"' "\"version\":\"1.0.0\",\"source\":$(source_at "$MINE" plugins/clam ',"ref":"main"')"; commit movedmain
moved;            want "…and the branch that is pushed has it" 0 "PUBLISH: ok"
printf '{"name":"shell","version":"1.1.0"}\n' > "$T/mp/plugins/clam/.claude-plugin/plugin.json"; market '"./plugins/tool"' "\"version\":\"1.1.0\",\"source\":$(source_at "$MINE" plugins/clam ',"ref":"shell-v1.1.0"')"; commit movedraised
moved --with-tag; want "…and so does the tag of a higher version" 0 "PUSH_WITH_TAG: shell-v1.1.0"
G reset -q --hard tagged
entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"' "$MINE" ./plugins/shell/; pinned tagged --with-tag; want "the path is written in another way" 0 "PUSH_WITH_TAG: shell-v1.1.0"
market '"./plugins/tool"' "\"version\":\"1.1.0\",\"source\":$(source_at "$MINE" plugins/shell ',"ref":"clam-v1.1.0"')" clam; commit clam
pinned tagged --with-tag; want "the marketplace has another name for the plugin: the tag has it too" 0 "PUSH_WITH_TAG: clam-v1.1.0"
market '"./plugins/tool"' "\"version\":\"1.1.0\",\"source\":$(source_at "$T/srv/new/renamed.git" plugins/shell ',"ref":"clam-v1.1.0"')" clam; commit clam
pinned tagged --with-tag; want "…also under the old name of the repository" 0 "PUSH_WITH_TAG: clam-v1.1.0"
market "$(source_at "$MINE" plugins/tool ',"ref":"main"')" "\"version\":\"1.1.0\",\"source\":$(source_at "$MINE" plugins/shell ',"ref":"shell-v1.0.0"')"; printf '{"name":"tool","version":"1.1.0"}\n' > "$SHELL_JSON"; commit copied
pinned tagged --with-tag; want "plugin.json has the name of another entry: the one with the folder counts" 3 'In the entry of shell set "source.ref" to shell-v1.1.0'
# the version of an entry is optional
bare() { printf '{"name":"shell","version":"%s"}\n' "$1" > "$SHELL_JSON"; market '"./plugins/tool"' "\"source\":$(source_at "$MINE" plugins/shell ",\"ref\":\"$2\"")"; commit bare; }
bare 1.1.0 shell-v1.1.0; pinned tagged --with-tag; want "the entry has no version: it may go out" 0 "PUSH_WITH_TAG: shell-v1.1.0"
bare 1.1.0 shell-v1.0.0; pinned tagged --with-tag; want "…and its tag has to be the right one" 3 'still installs shell-v1.0.0. In the entry of shell set "source.ref" to shell-v1.1.0'
bare 1.0.0 shell-v1.0.0; pinned tagged --with-tag; want "…and in the same version nothing is to do" 0 "PUBLISH: ok"; no_tag_line "…no tag"
entry 1.0.0 1.0.0 ',"ref":"shell-v1.0.0"'; printf '{"name":"shell"}\n' > "$SHELL_JSON"; commit noversion; G branch -f noversion; pinned noversion --with-tag; want "only the entry has a version: its tag is there, and it may go out" 0 "PUBLISH: ok"; no_tag_line "…no tag"
market '"./plugins/tool"' "\"version\":\"1.1.0\",\"source\":$(source_at "$MINE" plugins/shell ',"ref":"shell-v1.1.0"')"; commit noversion2; pinned noversion --with-tag; want "…and a tag that is not there is refused" 3 "after this push nobody could install shell"
printf '{"name":"shell","version":"1.1.0"}\n' > "$SHELL_JSON"
# owner/repo alone is a repository of GitHub, and not a folder
G config "url.$T/srv/.insteadOf" https://github.com/
entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"' new/renamed; pinned tagged --with-tag; want "the old name of the repository as owner/repo" 0 "PUSH_WITH_TAG: shell-v1.1.0"
entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"' x/mp; pinned tagged --with-tag; want "another repository as owner/repo" 0 "another repository than origin"; want "…it may go out" 0 "PUBLISH: ok"; no_tag_line "…no tag"
entry 1.0.0 1.0.0 ',"ref":"shell-v1.2.0"' new/renamed; pinned tagged; want "the same version, and a tag that is not there, as owner/repo" 3 "after this push nobody could install shell"
G config --remove-section "url.$T/srv/"
# the same version, and the entry goes to another repository
entry 1.0.0 1.0.0 ',"ref":"v9"' "$T/srv/o/fork.git"; pinned tagged --with-tag; want "the entry changed to a tag that another repository does not have: that is said" 0 "and that is not there"; want "…and it may go out" 0 "PUBLISH: ok"
entry 1.0.0 1.0.0 ',"ref":"v9"' "$T/srv/o/gone.git"; pinned tagged --with-tag; want "…or to an address that cannot be read" 0 "so it was not checked"; want "…and it may go out" 0 "PUBLISH: ok"
two() { # <source of shell> <source of the second entry> → both are entries of the folder plugins/shell
  printf '{"name":"fx-mp","plugins":[{"name":"stable","version":"1.0.0","source":%s},{"name":"shell","version":"%s","source":%s}]}\n' "$2" "$3" "$1" > "$T/mp/.claude-plugin/marketplace.json"; commit two; }
OLD=$(source_at "$MINE" plugins/shell ',"ref":"shell-v1.0.0"')
printf '{"name":"shell","version":"1.1.0"}\n' > "$SHELL_JSON"
two "$(source_at "$MINE" plugins/shell ',"ref":"shell-v1.1.0"')" "$OLD" 1.1.0; pinned tagged --with-tag; want "two entries for one folder: the one with the name of the plugin counts" 0 "PUSH_WITH_TAG: shell-v1.1.0"
two '"./plugins/shell"' "$OLD" 1.1.0; pinned tagged; want "…and when that one is a path, the plugin goes out as before" 0 "PUBLISH: ok"; no_tag_line "…no tag"
two '"./plugins/shell"' "$(source_at "$T/srv/o/gone.git" plugins/shell ',"ref":"v1"')" 1.1.0; pinned tagged; want "…also beside an entry of another repository that cannot be read" 0 "so it was not checked"; want "…it goes out" 0 "PUBLISH: ok"
two "$(source_at "$MINE" plugins/shell ',"ref":"shell-v1.1.0"')" "$(source_at "$MINE" plugins/shell ',"ref":"shell-v1.1.0"')" 1.1.0; pinned tagged --with-tag; want "two entries name the new tag: it goes out for both" 0 "PUSH_WITH_TAG: shell-v1.1.0"
for latest in ',"ref":"main"' ''; do for first in stable latest; do   # neither entry has the name of the plugin
  a=$(source_at "$MINE" plugins/shell ',"ref":"shell-v1.0.0"'); b=$(source_at "$MINE" plugins/shell "$latest"); [ "$first" = stable ] || { c=$a; a=$b; b=$c; }
  printf '{"name":"fx-mp","plugins":[{"name":"one","source":%s},{"name":"other","source":%s}]}\n' "$a" "$b" > "$T/mp/.claude-plugin/marketplace.json"; commit channels; pinned tagged --with-tag
  want "one entry follows the default branch${latest:+ by name} and another a tag, $first first: as a path" 0 "PUBLISH: ok"; no_tag_line "…no tag"
done; done
for first in stable latest; do
  a="\"name\":\"stable\",\"source\":$(source_at "$MINE" plugins/shell ',"ref":"shell-v1.0.0"')"; b="\"name\":\"latest\",\"source\":$(source_at "$MINE" plugins/shell ',"ref":"latest-v1.1.0"')"; [ "$first" = stable ] || { c=$a; a=$b; b=$c; }
  printf '{"name":"fx-mp","plugins":[{%s},{%s}]}\n' "$a" "$b" > "$T/mp/.claude-plugin/marketplace.json"; commit tags; pinned tagged --with-tag
  want "two entries with a tag, $first first: the one that has the new tag is published" 0 "PUSH_WITH_TAG: latest-v1.1.0"
done
printf '{"name":"fx-mp","metadata":{"pluginRoot":"./plugins"},"plugins":[{"name":"stable","version":"1.0.0","source":%s},{"name":"clam","source":"shell"}]}\n' "$OLD" > "$T/mp/.claude-plugin/marketplace.json"; commit root; pinned tagged; want "…and when the path starts at metadata.pluginRoot and the entry has another name" 0 "PUBLISH: ok"; no_tag_line "…no tag"
ln -s ../market.json "$T/mp/link"; mv "$T/mp/.claude-plugin/marketplace.json" "$T/mp/market.json"; mv "$T/mp/link" "$T/mp/.claude-plugin/marketplace.json"
entry() { printf '{"name":"shell","version":"%s"}\n' "$1" > "$SHELL_JSON"; market '"./plugins/tool"' "\"version\":\"$2\",\"source\":$(source_at "${4:-$MINE}" "${5:-plugins/shell}" "$3")"; commit entry; }
entry 1.1.0 1.1.0 ',"ref":"shell-v1.0.0"'; pinned tagged --with-tag; want "marketplace.json is a symbolic link: it is followed" 3 'set "source.ref" to shell-v1.1.0'
G reset -q --hard tagged
printf '{' > "$T/mp/.claude-plugin/marketplace.json"; commit broken; pinned tagged --with-tag; want "marketplace.json cannot be read: unknown, not a pass" 1 "cannot be read"
G reset -q --hard tagged; printf '\xef\xbb\xbf{"name":"fx-mp"}' > "$T/mp/.claude-plugin/marketplace.json"; commit bare; pinned tagged --with-tag; want "a byte order mark, and no list of plugins: nothing to compare" 0 "PUBLISH: ok"
G remote set-url origin "$T/srv/o/none/o/mp.git"; entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"'; pinned tagged --with-tag; want "the remote cannot be read: unknown" 1 "cannot be read"; G remote set-url origin "$SRV"
G remote rename origin up; pinned tagged --with-tag; want "the only remote has another name" 0 "PUSH_WITH_TAG: shell-v1.1.0"
G remote add origin "$T/srv/o/none/o/mp.git"; G fetch -q up; G update-ref refs/remotes/up/main tagged; pinned up/main --with-tag; want "two remotes: the one of --base is asked" 0 "PUSH_WITH_TAG: shell-v1.1.0"; G remote remove origin; G remote rename up origin
git init -q --bare -b main "$T/srv/store.git"; G remote set-url origin "$MINE"; G config "url.$T/srv/store.git.insteadOf" "$MINE"; pinned tagged --with-tag; want "the address is written in another way by url.insteadOf" 0 "PUSH_WITH_TAG: shell-v1.1.0"
G config --remove-section "url.$T/srv/store.git"; G remote set-url origin "$SRV"

# spec-example: release-of-a-pinned-plugin / no push leaves a tag out
state; market '"./plugins/tool"' '"source":"./plugins/shell"'; commit path; G branch -f bypath
entry 1.0.0 1.0.0 ',"ref":"shell-v1.0.0"'; pinned bypath --with-tag; want "from a path to a tag that is there, same version" 0 "PUBLISH: ok"; no_tag_line "…no tag"
G push -q origin :refs/tags/shell-v1.0.0
pinned bypath --with-tag; want "from a path to a tag that is not there, same version: the tag goes along" 0 "PUSH_WITH_TAG: shell-v1.0.0"
pinned bypath;            want "…and is refused when the caller pushes no tag" 3 "Publish it with /harness-devtools:plugin-deploy"
pinned HEAD --with-tag;   want "…and when the commit is out already, the next push brings the tag" 0 "PUSH_WITH_TAG: shell-v1.0.0"
entry 1.0.0 1.0.0 ',"ref":"shell-v0.9.0"'; pinned bypath --with-tag; want "to the tag of another version that is not there: refused" 3 'set "source.ref" to shell-v1.0.0'
pinned bypath;            want "…also when the caller publishes nothing" 3 "Name a tag that is there"
G push -q origin "$(G rev-parse bypath)":refs/tags/shell-v1.0.0
entry 1.1.0 1.1.0 ',"ref":"shell-v1.0.0"'; run publish --plugin-dir "$P" --base bypath; want "another plugin was raised and its entry stayed at the old tag: it may go along, and that is said" 0 "users stay at 1.0.0 until"
pinned HEAD --with-tag; want "…and publishing that plugin later does not pass over it" 3 'set "source.ref" to shell-v1.1.0'
entry 1.1.0 1.0.0 ',"ref":"shell-v1.0.0"'; pinned HEAD; want "main is ahead of the released version on purpose: a push that publishes nothing may go out" 0 "PUBLISH: ok"
entry 1.0.0 1.0.0 ",\"sha\":\"$SHA\""; pinned HEAD --with-tag; want "the present version was released from a commit: nothing to do" 0 "PUBLISH: ok"; no_tag_line "…no tag"
market '"./plugins/tool"' "\"source\":$(source_at "$MINE" plugins/shell ",\"sha\":\"$SHA\"")"; commit barecommit; pinned HEAD --with-tag; want "…also when the entry has no version" 0 "PUBLISH: ok"; no_tag_line "…no tag"
entry 1.0.0 1.0.0 ",\"ref\":\"shell-v0.8.0\",\"sha\":\"$SHA\""; pinned bypath --with-tag; want "…also with a ref beside it that is not there: nobody needs it" 0 "PUBLISH: ok"; no_tag_line "…no tag"
pinned bypath; want "…and when the caller publishes nothing" 0 "PUBLISH: ok"; run publish --plugin-dir "$P" --base bypath --with-tag; want "…and when it is the entry of another plugin" 0 "PUBLISH: ok"
entry 1.1.0 1.1.0 ",\"ref\":\"shell-v1.1.0\",\"sha\":\"$SHA\""; pinned HEAD; want "…and when it is the tag of this version" 0 "PUBLISH: ok"
entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"' "$T/srv/new/renamed.git"
run publish --plugin-dir "$P" --base bypath --with-tag; want "another plugin was raised to a tag that is not there, under the old name of the repository: refused" 3 "Publish shell first"
entry 1.0.0 1.0.0 ',"ref":"shell-v1.2.0"' "$T/srv/new/renamed.git"; pinned bypath; want "…and so is the plugin itself, in the same version" 3 "after this push nobody could install shell"
manifest 1.4.0 2.1.0; entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"'
run publish --plugin-dir "$P" --base bypath --with-tag; want "a wrong pin is said before the tag of another plugin" 3 "the pin went from"
manifest 1.4.0 2.0.0; entry 1.1.0 1.1.0 ',"ref":"shell-v1.1.0"'
run publish --plugin-dir "$P" --base bypath --with-tag; want "another plugin was raised to a tag that is not there: its commit does not go along" 3 "Publish shell first"
run publish --plugin-dir "$P" --base HEAD --with-tag;   want "…when it is out already, that is said" 0 "nobody can install shell now"
G push -q origin HEAD:refs/tags/shell-v1.1.0
run publish --plugin-dir "$P" --base bypath --with-tag; want "…and with its tag on the remote it may" 0 "PUBLISH: ok"; no_tag_line "…without a tag for this plugin"

# nobody is asked when nothing of this repository is installed from a tag
G remote set-url origin "$T/srv/o/none/o/mp.git"
state; printf '{"name":"shell","version":"1.1.0"}\n' > "$SHELL_JSON"; market '"./plugins/tool"' '"source":"./plugins/shell"'; commit paths; pinned published; want "only paths: the remote is not asked" 0 "PUBLISH: ok"
market "$(source_at "$T/srv/o/gone.git" plugin ',"ref":"v1"')" '"source":"./plugins/shell"'; commit foreign; pinned HEAD; want "…nor for an entry of another repository that did not change" 0 "PUBLISH: ok"
G remote set-url origin "$SRV"

state 2.1.0 2.1.0; market "$(source_at "$MINE" plugins/tool ',"ref":"tool-v2.1.0"')" '"source":"./plugins/shell"'; sed -i.bak 's/"name":"tool"/"name":"tool","version":"2.1.0"/' "$T/mp/.claude-plugin/marketplace.json"; rm "$T/mp/.claude-plugin/marketplace.json.bak"; commit both
run publish --plugin-dir "$P" --base published --with-tag; want "a plugin with a binary: the checks of its pin come as well" 0 "1 wrapper(s) checked"; want "…and the tag" 0 "PUSH_WITH_TAG: tool-v2.1.0"
G remote remove origin

echo "== a pin that cannot be read, or that is gone"
state; printf '{ "name": "tool", "version": "1.5.0" }\n' > "$P/.claude-plugin/plugin.json"; commit unreadable
run publish --plugin-dir "$P" --base published;  want "the pin cannot be read, its files changed, the version rose: not a pass" 4 "PUBLISH: unchecked"
run publish --plugin-dir "$P" --base published --release-checked; want "…until somebody looked at the release" 0 "PUBLISH: ok"
printf '{ "name": "tool", "version": "1.4.0" }\n' > "$P/.claude-plugin/plugin.json"; commit unreadable
run publish --plugin-dir "$P" --base published;  want "…and with the same version: refused" 3 "the pin cannot be read, and the plugin version did not rise"
echo note > "$P/README.md"; commit note
run publish --plugin-dir "$P" --base HEAD~1;     want "an unreadable pin does not hold back a change to the text" 0 "as published"
state; sed -i '' 's#releases/download/v$DESIRED_VERSION/#releases/latest/download/#; /DESIRED_VERSION=/d' "$P/bin/tool-wrapper.sh"
printf '{ "name": "tool", "version": "1.4.0" }\n' > "$P/.claude-plugin/plugin.json"; commit latest
run publish --plugin-dir "$P" --base published;  want "the pin was taken out and the version did not rise: refused" 3 "did not rise"
state; rm "$P/bin/tool-wrapper.sh"; printf '{ "name": "tool", "version": "1.4.0" }\n' > "$P/.claude-plugin/plugin.json"; commit gone
run publish --plugin-dir "$P" --base published;  want "the wrapper is gone and the version did not rise: refused" 3 "did not rise"
state; mkdir "$P/lib"; G mv -k plugins/tool/bin/tool-wrapper.sh plugins/tool/lib/ensure.sh; commit lib; G branch -f lib
manifest 1.4.0 2.1.0; commit pin
run publish --plugin-dir "$P" --base lib;        want "the download stands in lib/, where the pin is not read: a changed file still needs a raised version" 3 "did not rise"
state; printf '{ "name": "tool", "version": "1.4.0", }\n' > "$P/.claude-plugin/plugin.json"; commit broken; G branch -f broken
manifest 1.4.0 2.1.0; commit pin
run publish --plugin-dir "$P" --base broken;     want "the published manifest cannot be read: unknown, not a new plugin" 1 "PUBLISH: unknown"
state; G mv plugins/tool/.claude-plugin/plugin.json plugins/tool/plugin.json
sed -i '' 's/"binary_version": "2.0.0"/"binary_version": "2.1.0"/' "$P/plugin.json"; commit moved
run publish --plugin-dir "$P" --base published;  want "the manifest moved: the published one is still found" 3 "(published 1.4.0"

state; G mv plugins/tool plugins/renamed; sed -i '' 's/"binary_version": "2.0.0"/"binary_version": "2.1.0"/' "$T/mp/plugins/renamed/.claude-plugin/plugin.json"; commit renamed
run publish --plugin-dir "$T/mp/plugins/renamed" --base published; want "the folder has a new name: the published plugin is still found" 3 "(published 1.4.0"
state; mkdir "$T/mp/archive"; cp -R "$P" "$T/mp/archive/tool"; commit copy; G branch -f copy
G mv plugins/tool plugins/renamed; sed -i '' 's/"binary_version": "2.0.0"/"binary_version": "2.1.0"/' "$T/mp/plugins/renamed/.claude-plugin/plugin.json"; commit renamed
run publish --plugin-dir "$T/mp/plugins/renamed" --base copy; want "…two published folders have that name: unknown, not new" 1 "PUBLISH: unknown"
mkdir "$T/top"; cp -R "$T/mp/plugins/renamed/." "$T/top/"; N() { git -C "$T/top" -c user.name=t -c user.email=t@example.invalid "$@"; }
git init -q -b main "$T/top"; N add -A; N commit -qm a; mkdir -p "$T/top/plugins/tool"; N mv .claude-plugin bin plugins/tool/
sed -i '' 's/2\.1\.0/2.2.0/' "$T/top/plugins/tool/.claude-plugin/plugin.json"; N add -A; N commit -qm b
run publish --plugin-dir "$T/top/plugins/tool" --base HEAD~1; want "…it moved down from the top of the repository: still found" 3 "(published 1.4.0"
git init -q -b main "$T/subm"; mkdir "$T/subm/x"; cp "$T/mp/plugins/renamed/bin/tool-wrapper.sh" "$T/subm/"; git -C "$T/subm" add -A; git -C "$T/subm" -c user.name=t -c user.email=t@example.invalid commit -qm a
state; G rm -rq plugins/tool/bin; rm -rf "$P/bin"; G -c protocol.file.allow=always submodule --quiet add "$T/subm" plugins/tool/bin
printf '{ "name": "tool", "version": "1.4.0" }\n' > "$P/.claude-plugin/plugin.json"; commit sub; G branch -f sub
echo '# next' >> "$P/bin/tool-wrapper.sh"; git -C "$P/bin" -c user.name=t -c user.email=t@example.invalid commit -qam b; commit next
run publish --plugin-dir "$P" --base sub;        want "the wrapper stands in a submodule that moved: the version has to rise" 3 "did not rise"
G reset -q --hard published; rm -rf "$P/bin" "$T/mp/.git/modules"; G checkout -q -- .
SUM=$(cksum < "$T/mp/.git/index"); touch "$P/bin/tool-wrapper.sh"; run publish --plugin-dir "$P" --base published
[ "$SUM" = "$(cksum < "$T/mp/.git/index")" ] && ok "the index of the user is not written" || bad "the index changed"

echo "== two wrappers with pins of their own"
state; sed 's/"binary_version"/"binaryVersion"/; s/ToolMCP/Second/' "$P/bin/tool-wrapper.sh" > "$P/bin/second-wrapper.sh"
two() { printf '{ "name": "tool", "version": "%s", "binary_version": "%s", "binaryVersion": "%s" }\n' "$1" "$2" "$3" > "$P/.claude-plugin/plugin.json"; }
sed -i '' 's/) echo OtherFile/) echo OtherFile/; s/echo ToolMCP/printf "ToolMCP\\nSecond\\n"/' "$T/gh"
two 2.0.0 2.0.0 2.0.0; commit two; G branch -f two
run publish --plugin-dir "$P" --base two;        want "nothing changed" 0 "as published"
two 2.1.0 2.1.0 2.0.0; commit one-rose
run publish --plugin-dir "$P" --base two;        want "one pin rose with the version and the other did not: refused" 3 "the same version"
two 2.1.0 2.1.0 2.1.0; commit both-rose
run publish --plugin-dir "$P" --base two;        want "both pins rose with the version: both releases are checked" 0 "2 wrapper(s) checked"
two 2.0.0 2.0.0 2.1.0; commit other-rose
run publish --plugin-dir "$P" --base two;        want "the second pin rose and the version did not: refused" 3 "did not rise"
two 9.9.9 9.9.9 9.9.9; commit missing
run publish --plugin-dir "$P" --base two;        want "the pins name a release that does not exist: refused" 3 "publish the binary first"

echo "== the release of a wrapper"
state; sed -i '' 's#^REPO=.*#REPO="${TOOL_REPO:-o/tool}"#' "$P/bin/tool-wrapper.sh"; manifest 2.1.0 2.1.0; commit override
# spec-example: plugin-version-with-binary-pin / the repository of the wrapper cannot be read
run publish --plugin-dir "$P" --base published;  want "the repository cannot be read: unknown, not a pass" 1 "give it with --repo"
run publish --plugin-dir "$P" --base published --repo o/tool; want "…and given by hand it is checked" 0 "1 wrapper(s) checked"
manifest 9.9.9 9.9.9; commit missing
run publish --plugin-dir "$P" --base published --repo o/tool; want "…for real" 3 "publish the binary first"
state; sed -i '' 's/"binary_version"/"version"/' "$P/bin/tool-wrapper.sh"; printf '{ "name": "tool", "version": "2.0.0" }\n' > "$P/.claude-plugin/plugin.json"; commit own; G branch -f own
printf '{ "name": "tool", "version": "9.9.9" }\n' > "$P/.claude-plugin/plugin.json"; commit text
run publish --plugin-dir "$P" --base own;        want "the plugin version is the pin and has no release: refused, with the way out" 3 "also when only the plugin changed"
G reset -q --hard own; echo '# falls back to https://github.com/o/tool/releases/latest' > /dev/null
printf 'curl -fsSL "https://github.com/$REPO/releases/latest/download/$RELEASE_ASSET" -o "$HOME/bin/ToolMCP"\n' >> "$P/bin/tool-wrapper.sh"; commit fallback; G branch -f own
printf '{ "name": "tool", "version": "9.9.9" }\n' > "$P/.claude-plugin/plugin.json"; commit text
run publish --plugin-dir "$P" --base own;        want "…a wrapper that falls back to the last release changes nothing: refused" 3 "publish the binary first"

G checkout -q --orphan empty; G rm -rqf . ; G commit -q --allow-empty -m empty; G checkout -q -B fresh; G checkout -q published -- .; commit new
run publish --plugin-dir "$P" --base empty;      want "a new plugin with two numbers: refused" 3 "the same version"
manifest 2.0.0 2.0.0; commit same
run publish --plugin-dir "$P" --base empty;      want "a new plugin" 0 "(new plugin) → v2.0.0"
run publish --plugin-dir "$P" --base none;       want "nothing is published yet" 0 "(new plugin) → v2.0.0"
G checkout -qf main; G reset -q --hard published

echo "== a plugin at the top of its repository"
mkdir -p "$T/one/.claude-plugin" "$T/one/bin"; cp "$P/bin/tool-wrapper.sh" "$T/one/bin/"; cp "$P/.claude-plugin/plugin.json" "$T/one/.claude-plugin/"
O() { git -C "$T/one" -c user.name=t -c user.email=t@example.invalid "$@"; }
git init -q -b main "$T/one"; O add -A; O commit -qm base
sed -i '' 's/"binary_version": "2.0.0"/"binary_version": "2.1.0"/' "$T/one/.claude-plugin/plugin.json"; O commit -qam pin
run publish --plugin-dir "$T/one" --base HEAD~1; want "the pin rose and the version did not: refused" 3 "to 2.1.0"
[ "$(printf '%s\n' "$OUT" | grep -c .)" = 1 ] && ok "…with one line and nothing else" || bad "more than the answer" "$OUT"

# spec-example: plugin-version-with-binary-pin / the next version
echo "== next"
run next --version 6.1.0 --new-pin 6.2.0;    want "a plugin that shares the number of its binary" 0 "6.2.0"
run next --version 0.13.25 --new-pin 0.14.0; want "a plugin that had numbers of its own takes the number of the binary" 0 "0.14.0"
run next --version 1.14.0 --new-pin 0.17.0;  want "the plugin is ahead of the binary: refused, and the number for the next release is named" 3 "1.14.1"
run next --version 2.0.0 --new-pin 2.0.0;    want "already the same number" 3 "2.0.1"
run next --version 1.0 --new-pin 2.0.0;      want "not x.y.z" 2 "usage"
N() { git -C "$T/nx" -c user.name=t -c user.email=t@example.invalid "$@"; }
git init -q -b main "$T/nx"; mkdir -p "$T/nx/p/.claude-plugin"
both() { printf '{"name":"p","version":"%s","binary_version":"%s"}\n' "$1" "$2" > "$T/nx/p/.claude-plugin/plugin.json"; }
both 1.4.0 1.2.0; N add -A; N commit -qm "published"; both 1.4.1 1.2.0
run next --version 1.4.1 --new-pin 1.4.1 --plugin-dir "$T/nx/p" --base HEAD; want "the manifest has the new number, and the published plugin is below it: only the pin is behind" 0 "1.4.1"
N commit -qam "published"; run next --version 1.4.1 --new-pin 1.4.1 --plugin-dir "$T/nx/p" --base HEAD; want "…and refused when that number is published already" 3 "1.4.2"
both 3.3.3 3.3.3; cp -R "$T/mp/plugins/tool/bin" "$T/nx/p/bin"; N add -A; N commit -qm "both"
run publish --plugin-dir "$T/nx/p" --base HEAD~1; want "the release is only a draft: refused" 3 "still a draft"

echo "== ships"
export MARKETPLACE_SEARCH_ROOT="$T"
# spec-example: plugin-version-with-binary-pin / one plugin ships the binary
run ships --repo o/tool;   want "the plugin that downloads from the repository" 0 "$(printf 'tool\tfx-mp\t%s' "$P")"
[ "$(printf '%s\n' "$OUT" | grep -c .)" = 1 ] && ok "…once, and no other plugin" || bad "more than one line" "$OUT"
run ships --repo O/Tool;   want "GitHub does not tell names apart by case" 0 "fx-mp"
run ships --repo o/other;  if [ "$RC" = 0 ] && [ -z "$OUT" ]; then ok "no plugin ships it: exit 0 and no line"; else bad "no plugin ships it (exit $RC)" "$OUT"; fi
# spec-example: plugin-version-with-binary-pin / the repository has another owner now
sed -i '' 's/^case "\$3"/[ "$1 $2" != "repo view" ] || { case "$3" in o\/tool|old\/tool) echo o\/tool; exit 0 ;; *) exit 1 ;; esac; }\n&/' "$T/gh"
run ships --repo old/tool; want "the repository moved to another owner: listed" 0 "$(printf 'tool\tfx-mp\t')"
run ships --repo x/tool;   want "another owner that GitHub does not know: named, not left out" 3 "tool (fx-mp)"
sed -i '' 's/o\\\/tool|old\\\/tool/o\/tool|old\/tool|old\/former/; s/o\/tool|old\/tool)/o\/tool|old\/tool|old\/former)/' "$T/gh"
run ships --repo old/former; want "the repository has another name now: listed" 0 "$(printf 'tool\tfx-mp\t')"
git clone -q "$T/mp" "$T/mp2"
for old in mp mp2; do   # whichever of the two is found first
  mv "$T/$old/plugins/tool/bin/tool-wrapper.sh" "$T/aside"
  run ships --repo o/tool; want "a checkout with the same manifest lacks the wrapper ($old): the other one counts" 0 "$(printf 'tool\tfx-mp\t')"
  mv "$T/aside" "$T/$old/plugins/tool/bin/tool-wrapper.sh"
done
run ships --repo o/tool;   [ "$RC" = 0 ] && [ "$(printf '%s\n' "$OUT" | grep -c 'tool')" = 1 ] && ok "two checkouts of one marketplace: the plugin is named once" || bad "two checkouts (exit $RC)" "$OUT"
rm -rf "$T/mp2"
# spec-example: plugin-version-with-binary-pin / the download site cannot be read
sed -i '' 's#^REPO=.*#REPO="${TOOL_REPO:-o/tool}"#' "$P/bin/tool-wrapper.sh"
run ships --repo o/tool;   want "the download site cannot be read and the file names the repository: listed" 0 "$(printf 'tool\tfx-mp\t')"
run ships --repo o/tools;  if [ "$RC" = 0 ] && [ -z "$OUT" ]; then ok "…another repository whose name starts the same: not listed"; else bad "o/tools (exit $RC)" "$OUT"; fi
run ships --repo x/tool;   want "…the same name of another owner: not listed, but the plugin is named" 3 "cannot be read: tool (fx-mp)"
printf '%s\n' "$OUT" | grep -q "$(printf '^tool\t')" && bad "listed for another repository" "$OUT" || ok "…and no line on stdout"
mkdir "$P/lib"; mv "$P/bin/tool-wrapper.sh" "$P/lib/ensure.sh"
run ships --repo o/tool;   want "the download stands in lib/: listed" 0 "$(printf 'tool\tfx-mp\t')"
# spec-example: plugin-version-with-binary-pin / a plugin that is not in the marketplace's folder
# spec-example: plugin-version-with-binary-pin / the plugin stands in a repository of its own
cp -R "$P" "$T/kit"; sed -i '' 's/"name": "tool"/"name": "kit"/' "$T/kit/.claude-plugin/plugin.json"; sed -i '' 's#o/tool#o/kitrepo#' "$T/kit/lib/ensure.sh"
git init -q -b main "$T/kit"; git -C "$T/kit" add -A; git -C "$T/kit" -c user.name=t -c user.email=t@example.invalid commit -qm a
mkdir -p "$T/ext/.claude-plugin" "$T/ext/plugins"; printf '{"name":"ext-mp","plugins":[{"name":"kit","source":"./plugins/kit"}]}\n' > "$T/ext/.claude-plugin/marketplace.json"; git init -q "$T/ext"
git -C "$T/ext" -c protocol.file.allow=always submodule --quiet add "$T/kit" plugins/kit; rm -rf "$T/hold"; mv "$T/kit" "$T/hold.git-src"
run ships --repo o/kitrepo; want "the plugin is a submodule: listed" 0 "$(printf 'kit\text-mp\t')"
rm -rf "$T/ext"; mkdir -p "$T/ext/.claude-plugin" "$T/ext/plugins"; printf '{"name":"ext-mp","plugins":[{"name":"kit","source":"./plugins/kit"}]}\n' > "$T/ext/.claude-plugin/marketplace.json"
git init -q "$T/ext"; echo plugins/kit > "$T/ext/.gitignore"; cp -R "$T/hold.git-src" "$T/ext/plugins/kit"
run ships --repo o/kitrepo; want "the plugin is a clone that git ignores: listed" 0 "$(printf 'kit\text-mp\t')"
rm -rf "$T/ext/plugins/kit/.git"
run ships --repo o/kitrepo; want "the plugin is a plain folder that git ignores: listed" 0 "$(printf 'kit\text-mp\t')"
rm -rf "$T/ext"
mkdir -p "$T/ext/.claude-plugin"; printf '{"name":"ext-mp","plugins":[{"name":"far","source":{"source":"github","repo":"o/far-tool"}},{"name":"gone","source":"./plugins/gone"}]}\n' > "$T/ext/.claude-plugin/marketplace.json"
run ships --repo o/far-tool; want "a plugin whose source is the repository itself: listed" 0 "$(printf 'far\text-mp\t')"
run ships --repo o/gone;   want "a plugin of that name whose folder is missing: named" 3 "gone (ext-mp)"
run ships --repo o/other;  want "plugins elsewhere were not looked at, and that is said" 0 "not looked at"
rm -rf "$T/ext"
MARKETPLACE_SEARCH_ROOT="$T/none" run ships --repo o/tool; want "no marketplace could be read: unknown, not none" 1 "no marketplace"
# spec-example: plugin-version-with-binary-pin / only an installed copy is here
mkdir -p "$HOME/.claude/plugins/marketplaces"; G reset -q --hard published; G clean -qfd; cp -R "$T/mp" "$HOME/.claude/plugins/marketplaces/fx-mp"
MARKETPLACE_SEARCH_ROOT="$T/none" run ships --repo o/tool; want "only an installed copy is here: listed" 0 "$(printf 'tool\tfx-mp\t')"
want "…and that its source was not found is said" 0 "only the installed copy"
run ships --repo o/tool;   [ "$(printf '%s\n' "$OUT" | grep -c .)" = 1 ] && ok "a source checkout is here too: one line, and no note" || bad "installed and source" "$OUT"
G reset -q --hard published; G clean -qfd

echo; echo "plugin-release-check: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
