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
