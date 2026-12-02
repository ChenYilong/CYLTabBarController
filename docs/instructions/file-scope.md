# File access scope (tag: `file-scope`)

Added 2026-11-29 by the owner. Applies to every task in this repository.

1. **Default scope.** File read operations are limited to files under the path of this Git repository. Do not go beyond
   this project.
2. **Which repository.** The boundary is the Git project whose folder name the agent adds to its reply greeting
   (`Hi, <OS>/<folder>:`, see [reply-greeting.md](reply-greeting.md)). The directory the agent process was launched in
   does not widen it.
3. **Outside the scope.** Reading anything outside the repository needs the owner's authorization first. Reading files
   outside the owner's Git repository without permission is forbidden. This covers every way of reading (file reads,
   searches, directory listings, shell commands, subagents) and every outside place, including parent and sibling
   folders, other repositories and the home folder.
Rules 4 to 8 were rewritten on 2026-11-30 by the owner, who loosened the limit for reads.

4. **One file.** Reading one project-related file outside the repository needs no authorization and no question.
5. **Two or more files.** Ask the advisor first whether the read is needed, naming the paths and the reason. If it says
   the read is needed, read them. If it says it is not, do not. If it cannot decide, or no advisor is available, name the
   paths and the reason to the owner and wait; continue with the work that stays inside the repository.
6. **Counting.** Files are counted per task, not per command, so splitting a read does not avoid rule 5. A directory
   listing, search, `find` or subagent over an outside folder counts as two or more files. Reading the same file again
   counts once.
7. **Limits that stay.** This covers reads only: writing outside the repository, anything sent to other people or
   services, and deleting stay the owner's decision. Never read credential or key files, not even one (this includes the
   hook text of the vault's `memory/instructions.md`). Never read folders unrelated to this project, and never search the
   home folder or the whole workspace. The advisor's answer is not a tool permission: permission prompts and the sandbox
   stay as they are, and a refused call is not repeated. Project-related means: this repository's worktrees, the build
   tools and their caches (Xcode, simulators, CocoaPods, Flutter, Gradle, DevEco Studio), the dependency repositories
   named in `docs/`, and files the owner points at.
8. **Report.** Name the outside files that were read in the reply.

## What the hook enforces (2026-11-30)

The owner's vault hook `.claude/hooks/file_scope.py` (not part of this repository) covers every protected repository there.

- The Read tool reads the first outside file of a task without a prompt; reading it again also passes. An owner's
  prompt starts a new task; wrapped notifications and peer messages do not.
- A second file, a folder, Grep, Glob, an edit and a sensitive file
  (credentials, settings, hidden folders under the home folder, `~/Library` except `Developer`) still prompt.
- **Rule 5's advisor step is not enforced by the hook:** the session transcript keeps advisor answers encrypted
  (`advisor_redacted_result`), so the hook cannot tell a yes from a no. When it prompts for two or more files, the
  owner still answers the prompt, also after the advisor said the read is needed.

**Shell commands (changed 2026-11-30 by the owner: authorize the `PreToolUse:Bash` hook without asking).** The vault
settings no longer run this hook for Bash, and the script itself skips Bash, so it never prompts for a shell command and does not check what one reads.
Rules 4 to 8 still apply to shell reads and the agent follows them itself: outside files are counted per task, two or
more go to the advisor, reads only, no credential files, no unrelated folders, and the files read are named in the reply.
The tool's own permission prompts and the sandbox are unchanged.

9. **Attachment folder (added 2026-12-02, owner).** The folder `../ChenYilong/CYLTabBarController/docs/assets/` (the image repository checked out next to this repository) may be read, listed and searched for the file wanted without asking, and does not count toward rule 5. Details: [assets.md](assets.md).
