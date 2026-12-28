# Task workflow and sessions (tag: `task-workflow`)

Full text of the `task-workflow` rules. [AGENTS.md](../../AGENTS.md#task-workflow-and-sessions-tag-task-workflow) keeps the summary of this tag;
read this file when a task touches the tag. Moved verbatim from AGENTS.md on 2026-11-22 (instruction files are organized
by tag; agent files are 200 lines or less, full-text tag files like this one may be longer: see [instructions.md](instructions.md)).

- **Record every task in `docs/` before starting it (added 2026-11-12)**: before any task, find the most relevant existing document in `docs/` (create one only when none fits) and add a `TODO` entry with the task's full context, the user's requirements, and the user's prompt quoted verbatim. Then start the work. When the task is finished, change that entry to `DONE` with the result and its evidence (commits, tests, screenshots). Purpose: if the work is interrupted, the next session can find the context again.
- **Start every task with other sessions, a TODO header, a task document and a score (added 2026-11-18)**: this extends the rule above. Full steps: the `cyl-task-workflow` skill.
  1. **Check other sessions first.** Before any work, list the other agent sessions (for example `ListAgents`) and read their current tasks, which are usually marked as `TODO` at the top of each session. If no session is editing the same branch, continue. If one is, check whether its task duplicates yours: if it does, do not do it twice; agree with that session who does what. If it does not, continue, and tell that session which files you will change.
     **Session roles by name (added 2026-11-19).** Before starting a task, check the names of the active sessions (for example with `ListAgents`). A session whose name starts with `Mac` (case-insensitive) mainly develops and tests the iOS side; a session whose name starts with `Win` (case-insensitive) mainly develops the other platforms (Android, HarmonyOS, React Native, Flutter, WeChat Mini Program). When sessions of both kinds are active, prefer to assign each platform's tasks to the matching session (iOS work to a `Mac` session, other platforms to a `Win` session), by message, instead of doing all of it in one session. When no session follows this naming, skip this rule and finish the task on your own.
  2. **TODO and branch at the top.** The first message of the task starts with a `TODO` list of the task's items and the current branch (`git branch --show-current`).
  3. **Write the task into `docs/` with a scoring rubric.** The `TODO` entry in the most relevant document (create one when none fits) holds the context, the user's prompt quoted verbatim, and the acceptance criteria: what scores 100 (full marks) and what scores 60 (pass), item by item.
  4. **Score until it passes.** Score the work against the rubric after each step. Below 60 the task must not be stopped or handed back: keep working and scoring until it reaches at least 60.
  5. **Explain the missing points.** When the final score is below 100, say why it cannot reach 100, and print every missing point as a `TODO` (item, points, reason) at the very end of the session's final message.
  6. **Update the task document** written at the start: the final score, the missing-point `TODO`s and the evidence (commits, tests, screenshots); `DONE` only at 100.
- **A hung emulator: tell the other sessions, then restart it (added 2026-11-18)**: when an emulator or simulator (Android, HarmonyOS, iOS) is hung (commands time out, the package manager does not answer, apps do not install or launch), it stays hung until it is restarted. When one does not open, the restart is also the first strategy. Do not ask the user whether to restart: first tell the other sessions that use it (a message to each, naming the device), then restart it from the command line right away. **After every restart, tell all active sessions (not only the ones that used it; added 2026-11-18)** that the emulator is available again, naming the device, and ask each to resume any task it paused because the emulator could not start or was hung. If it hangs again after the restart, look for the cause (for example another process polling `adb` in a loop) and report it to the user and that session. Commands: the `cyl-task-workflow` skill, "Hung emulator".
  6. **When to print it (added 2026-11-25, owner):** only with substantial progress, a score change or a new missing point, and then only the rows that changed this turn (the full table on request). A pure notification, an FYI or a turn that changed nothing gets no table.

## Review a question before asking the owner (added 2026-11-30, owner)

At the end of a turn, when the default model has a question or wants a confirmation from the owner:

1. **Check the records.** This task's log in `docs/`, the memory files `MEMORY.md` lists for the topic, and the vault's
   `Context/` (name exact files; the `file-scope` rule applies, so two or more outside files go to the advisor first).
2. **Ask the advisor** whether the owner needs to be asked.
3. **The advisor may decide** only when a written instruction or an earlier owner decision covers the question. Carry the
   decision out. In the reply, cite the source and list each question decided this way, so the owner can overrule it.
4. **Ask the owner** when the records do not cover it, or the advisor cannot decide or is unavailable.
5. **Always the owner's:** destructive, irreversible or outward actions (merging to master, tags, pod publish,
   force-push, deleting branches, messages to outside services), merging a pull request, credentials and money,
   permissions, sandbox and settings, permission prompts, anything the owner refused, facts only the owner knows (such as
   an app ID), and the release and owner decision items of a merge rubric. The advisor's answer is never a permission.
6. **Record it** in the task log: "decided by the advisor, basis: …". This repository is public: name the basis, never
   copy memory or `Context/` content into it.

**What the hook enforces.** The owner's vault hook `.claude/hooks/owner_question_gate.py` (not part of this repository)
runs when a turn ends. A hook cannot call the advisor. When the last reply asks something, it stops the turn from ending
once and tells the model to do steps 1 and 2. It does not check that they were done or what the advisor answered
(the transcript keeps advisor answers encrypted). It finds questions by question marks and a few Chinese phrases, so it
can miss one or hold a reply without one. On any error the turn ends normally. It does not cover the question tool used
in the middle of a turn.
