# Instruction files: tags and the 200-line limit (tag: `instructions`)

Added 2026-11-22 by the owner. Applies to every instruction file of this repository: `AGENTS.md` (loaded through
`CLAUDE.md`), `instructions.md`, `docs/instructions.md`, and any agent file added later (for example a `CLAUDE.md`
with content of its own).

1. **Classify by tag.** Every rule belongs to one tag, a keyword such as `testing`, `windows-harmonyos` (Windows
   scenarios), `macos` (macOS-only scenarios), `documentation`, `git`, `code`. Each tag is a visible heading in the
   instruction file, written `## <Title> (tag: `<tag>`)`; no tag heading is hidden or folded away.
2. **200 lines or less.** An agent file is 200 lines or less. When a tag's content does not fit, the heading keeps a short
   summary and the rest goes where it fits: a rule to `docs/instructions/<tag>.md` (one file per tag), linked from the
   heading with a relative path (`docs/instructions/<tag>.md` from the repository root); a how-to to a `cyl-*` skill; the
   code map and background to `docs/instructions/learn-codebase/`. The full-text tag files may be longer than 200 lines.
3. **Read on demand.** The summary under each heading is always read; the tag's file is opened when a task touches the
   tag (its keyword, platform or scenario), so the detail is read only when it is needed.
4. **Moving text.** Rules are moved verbatim, never dropped; a new rule goes under its tag's heading (summary) and into
   the tag's file (full text). A new tag gets a heading, a row in the tag table of `AGENTS.md` and its own file.
5. **Read-in-full files (added 2026-11-22, owner).** A file the owner marks as "read in full" before any task (today
   [behavioral.md](behavioral.md),
   tag `behavioral`) is linked at the very top of the root instruction files (`AGENTS.md`, `instructions.md`; `CLAUDE.md`
   loads `AGENTS.md`) under its own tag heading, with the words "read in full"; it is read completely before any task,
   not only when its tag is triggered. When a root instruction file would pass 200 lines, the overflow goes first to
   where it fits: the matching file in `docs/instructions/` (rules), a `cyl-*` skill (how-to) or `docs/instructions/learn-codebase/` (code
   map and background). The files read in full only before their operations are in rule 6.
6. **Read a tag file in full before its operations (added 2026-11-22, owner).** Before any git operation (commit,
   push, pull, rebase, merge, branch, tag, reset, pull request), read [git.md](git.md) (tag `git`) in full, every line,
   then run the git command. The `git` headings of `AGENTS.md` and `instructions.md` repeat this.
   The same holds for examples (the owner's rule since 2026-12-09; this entry added 2026-12-27, when the owner repeated it): "Before performing any 'example' operations, you must
   thoroughly read the corresponding 'example' tag file and then proceed with the 'example' operations."

   | Before | Read in full | Tag |
   |:---|:---|:---|
   | a git operation, as listed above | [git.md](git.md) | `git` |
   | an example operation: create, change, build, run or screenshot an example, including any change to an example app or project, its README row or its dependency declarations (not the library modules in the non-standalone include of `Example-Android/settings.gradle.kts`: `tabpages`, `cylutils`, `cylbadge`, `cylanimateditem`, `cyltabbar`) | [examples.md](examples.md) | `examples` |
   | a CI/CD operation | [ci-cd.md](ci-cd.md) | `ci-cd` |
7. **Check.** `wc -l AGENTS.md instructions.md docs/instructions.md` prints every file at 200 lines or less.

Current tags and files: the table at the top of [AGENTS.md](../../AGENTS.md).
