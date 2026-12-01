# Working in <project>

`~/<path>/<project>` is the **live copy**: <what runs from it, e.g. "the local
site at http://localhost:3000 (`npm run dev`)" or "what gets deployed">.  Several
Claude sessions may be working here at the same time.

## Rules

1. **Never edit in the live copy.**  It stays on `main` and only receives
   merges.  Work in your own worktree:

   ```sh
   wt new <task>        # ~/dev/<project>-<task>, branch <task>, own port
   ```

   (Without the `wt` helper: `git worktree add ~/dev/<project>-<task> -b <task> main`.)
   Use a short task name (`header`, `contact-form`).  Reuse an existing
   worktree only if it is yours (check `WORKLOG.md`).

2. **Sign in on `WORKLOG.md` first** (the one in the live copy, not your
   worktree's): add a line under *Active* with the date, your session name,
   worktree, port, what you are doing and the files you expect to touch.
   Read the other active lines; if someone is in the same files, message
   that session (ListAgents / SendMessage) or ask the user before going on.

3. **Test on your own dev server, never on the live one.**  Start it from
   your worktree on your port:

   ```sh
   <dev command, e.g. "npm run dev -- --port $(wt port)">
   ```

   Leave it running when you are done and give the user the URL
   (`http://localhost:<port>`), so they can look and give hints.  Don't stop or
   restart the live server.  <test command, e.g. "npm test", if there is one>

4. **Commit on your branch; going live is the user's call.**  When done, tell
   the user what changed and where to look.  When they say "merge it":

   ```sh
   git -C ~/dev/<project>-<task> rebase main   # if someone merged first
   wt done <task>                               # merge into the live copy, remove the worktree
   ```

   Stop your dev server first.  Then move your WORKLOG line to *Done*.

5. **After a merge:** <what the live copy needs, e.g. "nothing, the dev server
   reloads" / "npm install if package.json changed" / "npm run build" /
   "deploying to the internet is a separate step: <how>, only when asked">.

## Project notes

<stack, where things are, anything a new session should know; or "see README.md">
