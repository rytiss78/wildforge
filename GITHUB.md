# GitHub — syncing Wildforge

This project lives at **https://github.com/rytiss78/wildforge**. This page covers the
push path; the Godot engine and build details stay in
[`native/docs/godot-workflow.md`](native/docs/godot-workflow.md).

## Files that push

| File | Role |
| --- | --- |
| `push-to-github.cmd` | One-click helper: status → optional commit → push |
| `.github/workflows/checks.yml` | Runs `check`, `smoke`, `integration`, `coop`, `shared-review` and `coop-dropin` on every push to `main` and on pull requests |
| `.github/PULL_REQUEST_TEMPLATE.md` | PR template used by GitHub |
| `.github/ISSUE_TEMPLATE/` | Bug and feature issue forms |
| `.github/CONTRIBUTING.md` | How to contribute |
| `.mcp.json` | Godot MCP server configuration (Claude Code) |

## One-time setup

1. **Git** — install Git for Windows (https://git-scm.com/) or use the copy at
   `C:\Program Files\Git\bin\git.exe`. The helper finds either automatically.
2. **GitHub CLI** — bundled at `tools\github-cli\bin\gh.exe`. Run it once to
   authenticate: `gh auth login`, then pick GitHub.com in the browser.
3. **Branches** — `main` is the release branch. Work happens on branches like
   `claude/project-thread-*` or your own short name (`feat/…`, `fix/…`). Push
   the branch you are on; the checks workflow runs on it.

## Pushing

```
push-to-github.cmd                  # push the current branch without a commit
push-to-github.cmd "message here"   # stage tracked changes, commit “message here”, push
```

The helper never stages untracked files — anything that looks like scratch or
build output stays local. If you want a file committed, `git add` it first.

For manual control:

```powershell
git status --short --branch     # what will be pushed and against what
git add -u                      # stage tracked changes only
git commit -m "what changed"
git push origin <branch>
```

Release notes: branches pushed are checked by the `Checks` workflow; a failed
run names the false checks in its log artifact. Only push after
`node scripts/agent-workflow.mjs check` passes.

## Creating releases

Releases are built locally by the `build` action in
[the Godot workflow](native/docs/godot-workflow.md) and published from the
Windows PC. See `native/docs/` for the release notes for each build and
[`package.json`](package.json) for the current build number (`34`).
