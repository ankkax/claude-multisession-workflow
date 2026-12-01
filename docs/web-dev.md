# Website project: live site + dev versions

The example: Harri's site lives in `~/sites/harri-site`, runs at
`http://localhost:3000`, and he wants Claude to work on dev versions next to it.

## The picture

```
~/sites/harri-site          main branch      localhost:3000   the live copy, only gets merges
~/dev/harri-site-header     branch header    localhost:3001   Claude session 1
~/dev/harri-site-contact    branch contact   localhost:3002   Claude session 2
```

All three are the same git repo (git worktrees share one history), so
merging a branch puts its commits straight into the live copy.

## 1. One-time setup

### The project must be a git repo

```sh
cd ~/sites/harri-site
git status || { git init -b main && git add -A && git commit -m "Site as it is"; }
```

Make sure `node_modules/`, build output (`dist/`, `.next/`, ...) and `.env`
files are in `.gitignore` before the first commit.

### Install the `wt` helper

```sh
git clone https://github.com/ankkax/claude-multisession-workflow.git ~/src/claude-multisession-workflow
install -Dm755 ~/src/claude-multisession-workflow/scripts/wt ~/.local/bin/wt
```

`~/.local/bin` must be on your `PATH` (it is on Omarchy).  What `wt` does:

| Command | What it does |
| --- | --- |
| `wt new header` | worktree `~/dev/harri-site-header` on a new branch `header`, copies your untracked `.env*` files, runs `npm ci` / `pnpm install` / ... if there is a lockfile, picks a free port (3001, 3002, ...) |
| `wt list` | all worktrees with branch and port |
| `wt port` | the port of the worktree you are in |
| `wt done header` | merges `header` into the live copy, removes the worktree and branch (refuses if anything is uncommitted) |
| `wt drop header` | throws `header` away without merging: removes the worktree and branch (refuses if that would lose uncommitted changes or unmerged commits; `wt drop -f header` discards them) |

Ports start at 3001; change with `WT_PORTS=5174 wt new ...` (Vite users,
say).  Worktrees go to `~/dev`; change with `WT_ROOT`.

### Add the rules for Claude

```sh
cp ~/src/claude-multisession-workflow/templates/CLAUDE.md .
cp ~/src/claude-multisession-workflow/templates/WORKLOG.md .
echo WORKLOG.md >> .gitignore
```

Fill in `CLAUDE.md`.  For a typical Vite / Astro / Next site:

- live copy: `the local site at http://localhost:3000 (npm run dev)`
- dev command: `npm run dev -- --port $(wt port)` (Next: `npx next dev -p $(wt port)`;
  plain HTML: `python -m http.server $(wt port)`)
- after a merge: `nothing, the dev server reloads; npm install if package.json changed`

Then commit:

```sh
git add CLAUDE.md .gitignore && git commit -m "Claude Code workflow"
```

`CLAUDE.md` is committed (every worktree gets it); `WORKLOG.md` is not (there is
exactly one, in the live copy, that all sessions share).

## 2. Day to day

1. Keep the live site running as usual (`npm run dev` in `~/sites/harri-site`).
2. Open Claude Code **in the live folder**:

   ```sh
   cd ~/sites/harri-site && claude
   ```

   and ask: *"make the header sticky and a bit smaller"*.
3. Claude runs `wt new header`, signs in on `WORKLOG.md`, makes the change,
   starts the dev server on its port and tells you *"look at
   http://localhost:3001"*.
4. Open it next to the live site, compare, and give hints (*"less padding"*,
   *"the logo is too big on mobile"*).  For visual feedback a screenshot or a
   rough drawing pasted into the chat (Ctrl+V) works well.
5. Happy?  Say **"merge it"**.  Claude stops its dev server, runs `wt done
   header`, and the live site on port 3000 has the change.

Want two things at once?  Open a second terminal, `cd ~/sites/harri-site &&
claude`, ask for something else.  It gets its own worktree and port and sees
the first session in the work log.

## 3. Conflicts

- **Same files:** the work log lists the files each session expects to touch.
  A session that finds someone in the same files messages that session or
  asks you first.  Usually you just do the two tasks one after the other.
- **Someone merged first:** before merging, a session rebases its branch on
  `main` (`git rebase main` in its worktree), fixes what conflicts and checks
  its dev server again.
- **package.json changed:** after merging, run `npm install` in the live copy
  (or put that in rule 5 of `CLAUDE.md` so Claude says so).

## 4. Going to the internet

This setup only covers your machine: the "live copy" is the local site.  If
the site is also deployed (a server, Netlify, GitHub Pages ...), keep
deploying the way you do now, from the live copy, after merging.  Write the
deploy step into rule 5 of `CLAUDE.md` with "only when asked", so Claude
never deploys on its own.

## 5. Cleaning up

```sh
wt list                     # anything left over?
git -C ~/dev/harri-site-x status          # uncommitted work?
git -C ~/sites/harri-site log main..x     # commits not merged?
git -C ~/sites/harri-site worktree remove ~/dev/harri-site-x && git -C ~/sites/harri-site branch -D x
```
