# CLAUDE.md

RTK condenses command output through a hook. Treat the condensed output as the complete result, and do not pipe it through `grep`. A truncated result names its own recovery path. Use `rtk bypass` only when a result is unusable: empty when output was expected, contradicting its exit code, or garbled. Redirect a slow command to a file in the scratchpad, then search the file. Never re-run a slow command to filter it.

## Writing

Applies to chat, comments, docs, commit messages, PR bodies.

- Close on a concrete detail. No closing moral about the category.
- State the choice. Cut "X rather than Y" and "X, not Y".
- Name the thing. No bare "that job", "this pattern", "that asymmetry".
- Inanimate things take no agency. A comma does no job.
- One idea per sentence. Split on "and"; keep both halves when both carry information.

## Git

- Stage files by path. `git add -A` is denied.
- In OpenCode, add `Assisted-by: OpenCode:<model ID>` to each new commit. Use the session's model ID.
- Pushing and pull requests depend on who owns the repo:
  - Personal repos (`JP-Ellis` on GitHub, or `git.jpellis.me`): push and open the PR once the work is ready.
  - Repos where I contribute often (several of my PRs already merged): push and open the PR as a draft.
  - Any other repo: ask before pushing.
- A commit message explains the intent of its own change. Give it the depth it needs — git history outlives any forge.
- A repo's own PR template takes precedence over the style below.
- PR bodies stay succinct. The diff does the heavy lifting.
  - Very small PR: a few lines covering what changed and why.
  - Substantial PR: use these sections, in order:
    - `Summary`: the high-level change, only what the end user cares about. Dot points work well.
    - `Breaking Changes`: only when applicable, framed as end-user impact.
    - `Motivation`: why the change ought to be merged at all.
    - `Details` (optional): context the diff does not give. Alternatives considered or removed when relevant, and anything the reviewer should look at closely.
    - `Related`: PRs, issues or commits, including `fixes`/`closes` keywords.

## Code Style

- Comments and docs describe current behaviour. Give a reason only when it is non-obvious, in one to three lines.
- Keep history, process and README restatement out of source and docs files. That material belongs in commit messages and PR bodies. A historical reason that constrains present code stays: a compat shim, an upstream workaround.
- Section markers: `[#|//] MARK: Name`.

## Tests

- Test behaviour a caller can observe. Skip trivial code, framework behaviour and private helpers.
- Write the fewest tests that would catch a regression. One test per behaviour.
- Every test exercises real project code. Mock only what the test cannot reach: network, clock, paid or slow services. A test whose subject is mocked tests nothing.
- Combine cases with the same shape into one table: `pytest.mark.parametrize` with `pytest.param(..., id=...)`, `rstest` `#[case]`, `it.each`.
- A test explains itself through its name, case ids and assertions. A comment is the last resort.
