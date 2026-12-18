# claude

Claude Code config: global `CLAUDE.md`, the `reviewer` agent and skills.
opencode uses them too (see the `opencode` package): it reads the `CLAUDE.md`
files and skills itself, and its `reviewer` agent loads
`~/.claude/agents/reviewer.md` as its prompt, so keep that path.

Stow it with `--no-folding`, so `~/.claude/skills` and `~/.claude/agents` stay
real folders and only these files are linked. Otherwise stow links the whole
folder, and skills or agents created later would land in this public repo:

```sh
stow --no-folding -d ~/Workspaces/Github-Wabri/Personal/dotfiles/wt1 -t ~ claude
```

`suse/CLAUDE.md` is not stowed: it's linked by hand into each SUSE workspace
folder so it loads for every repo and worktree below them:

```sh
for d in Github-Suse Gitlab-Suse OpenBuildService-Gpuliti; do
  ln -s ~/Workspaces/Github-Wabri/Personal/dotfiles/wt1/claude/suse/CLAUDE.md ~/Workspaces/$d/CLAUDE.md
done
```
