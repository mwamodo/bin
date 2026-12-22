# Working files

Write working files (notes, handoff briefs, screenshots, probe scripts, test logs, HTML reports) into the Obsidian vault at `~/notes/scratchpads/<project>/`, in a task-named subfolder. The session scratchpad and `/tmp` hold only throwaway intermediates.

- Name the folder after the project: the same name as its folder in `~/notes/work/` when there is one, in lowercase (`gbpn`). The repo and its worktrees share that one folder (`gbpn-ai` → `gbpn`). Use the existing folder; create a new one only when none fits.
- Add every new file or folder to that project folder's `index.md`: what it is, the date, and whether it's safe to clean up.
- Leave everything else in the vault untouched. The user does all cleanup. Notes outside `scratchpads/`, such as `work/gbpn/GBPN.md`, are the user's: edit them only when asked.
- Commit and push every change you make in `~/notes` before you end your turn. Other agents and the obsidian-git plugin write there too, so stage only your own files and run `git pull --rebase --autostash` before you push. When a pull conflicts in a file you edited, keep both sides where they can stand together (two entries added to one `index.md`); where they contradict, stop and ask the user which to keep.

# Passing on reviews

When you pass on a code review from a subagent or another session, list every finding, one line each, and save the full list in the task's vault folder. Whoever fixes the code sees only what you pass on.

# Decisions built on a false premise

When checking shows that the reason behind a user's decision isn't true, stop and ask before building that part, and say what you found.

# Git worktrees

Every new worktree, in any repo, goes in `~/develop/worktrees/<repo>-<task>`, created with `git worktree add`, including where Herd's tools suggest `workspaces create`.

For a Laravel repo, run `herd link <folder-name>` inside the worktree so it serves at `<folder-name>.test` (`gbpn-ai` → `gbpn-ai.test`), and set `APP_URL` in its `.env` to match. Add `--secure` when the app needs HTTPS.

# Checking UI changes

Open every UI change in a browser yourself (prefer the user's Chrome when available) before handing it off or marking a PR ready. Walk each affected screen and state, and put screenshots in the PR's Evidence section. If you can't open it, keep the PR a draft and list what's unchecked.

# Logging work to the journal

When the user asks you to log work with the Mwamodo MCP, attach both to the entry:

- **Session** in `session_url`: `claude://resume?session=<$CLAUDE_CODE_SESSION_ID>` from Claude Code, `codex://threads/<UUID>` from Codex.
- **Commit** in `references`, when the work has one that is pushed: label `Commit <short sha>`, with its GitHub URL.
