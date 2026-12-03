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
