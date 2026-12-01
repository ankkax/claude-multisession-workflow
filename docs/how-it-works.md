# How it works

## The rules (what `CLAUDE.md` tells every session)

1. **The live copy is never edited directly.**  It stays on the main branch
   and only receives merges.  Whatever runs from it (a local site, your
   desktop config, a deployed app) keeps working while you experiment.
2. **One worktree per task.**  `git worktree add` makes a second checkout of
   the same repo in another folder, on its own branch.  Sessions can't step
   on each other's unsaved edits, and every branch can be merged or thrown
   away on its own.
3. **Sign in on the work log first.**  One line per task in `WORKLOG.md`: date,
   session, worktree, port, what, files.  Before starting, a session reads
   the other lines; if someone is in the same files it messages them or asks
   you.
4. **Test in isolation.**  A dev server on its own port, a test database, a
   nested desktop session: whatever lets you see the change without touching
   the live thing.
5. **You decide when it goes live.**  A session commits on its branch,
   shows you the result and waits.  "Merge it" makes it live.

## Why the work log isn't committed

It describes what is happening *right now* on this machine.  Committed, it
would be on every branch in a different state and cause merge conflicts of
its own.  There is exactly one copy, in the live folder, and all sessions
edit that one.

## Several sessions talking to each other

Claude Code sessions on the same machine can find each other and send
messages (the ListAgents and SendMessage tools).  Rule 2 in the template
uses that: a session that wants to touch files another session listed asks
that session first, e.g. *"I need to change Header.tsx too, are you done
with it?"*.  If that doesn't settle it, it asks you.

## Memories

Telling Claude *"remember ..."* saves a note for that project folder that
later sessions see as well.  Good ones:

- *"remember to leave the dev server running when you're done so I can look"*
- *"remember that I want to see screenshots of mobile width too"*

## Tips

- **Start Claude in the live folder**, not in a worktree; it reads
  `CLAUDE.md` there and makes its own worktree.
- **Short task names**: they become folder and branch names.
- **Show, don't describe**: paste screenshots or rough drawings for anything
  visual.
- **Things that need a restart** after a merge (a server, compiled plugins,
  new environment variables): put them in rule 5 so Claude tells you.
- **Leftovers**: `git worktree list` shows forgotten worktrees.  Check they
  have nothing uncommitted or unmerged before removing them.
- **Same idea, any project**: only rule 3 (how to test safely) really changes
  between projects.  Spend a minute on it.
