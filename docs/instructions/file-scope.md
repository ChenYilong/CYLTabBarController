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
4. **Asking.** When a task needs an outside file, name the path and the reason, then wait for the answer before reading.
   Continue with the work that stays inside the repository.
5. **Advisor check (added 2026-11-30 by the owner).** When a task needs to **read** something outside the repository that
   belongs to this project's work, ask the advisor first, naming the paths and the reason. If it finds the read necessary
   for the current task and no wider than needed, this stands in for the question of rule 4. Without an advisor, rule 4
   applies. Project-related means: this repository's worktrees, the build tools and their caches (Xcode, simulators,
   CocoaPods, Flutter, Gradle, DevEco Studio), the dependency repositories named in `docs/`, and files the owner points at.
6. **What the advisor does not decide.** It grants no permission: the tool's permission prompts, the sandbox and the
   owner's refusals stay as they are, and a refused call is not repeated. Writing outside the repository, anything sent
   to other people or services, deleting, and credentials stay the owner's decision.
7. **No unrelated reading.** Folders that have nothing to do with this project are never read, with or without the
   advisor: no searches over the home folder or the whole workspace. Name the exact paths, and put the reads one need
   takes into one command, so no resources are wasted.
