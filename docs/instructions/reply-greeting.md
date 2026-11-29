# Reply greeting (tag: `reply-greeting`)

Added 2026-11-28 by the owner. Applies to every reply in this repository.

1. Start every reply with a greeting, then give the answer.
2. Format: `Hi, <OS>/<folder>:`
   - `<OS>`: the operating system of the session (`macOS`, `Windows`, `Linux`).
   - `<folder>`: the folder name of the Git project the session works on, that is, the last path component of its
     repository root (the directory the session `cd`s into). It is never the directory the agent process was launched in.
3. Example: an agent launched in `/Volumes/obsidian/chenyilong/chenyilong` that works in the Git project
   `/Volumes/obsidian/chenyilong/chenyilong/CYLTabBarController` starts its reply with `Hi, macOS/CYLTabBarController:`.
   `Hi, macOS/chenyilong:` is wrong: `chenyilong` is only where the agent was launched.

Changed 2026-11-29 by the owner: the earlier wording, "the session's working folder", could be read as the launch directory.
The same project name also sets the file access scope ([file-scope.md](file-scope.md)).
