# Tasks

- [ ] 1 Use the patched git for a few weeks, including a repository on a network share
- [x] 2 Add a test to `t/t0033-safe-directory.sh` (2026-12-22: on Git for Windows `main` without the
      fix it takes 22 s and fails; with the patch 24 of 24 pass)
- [ ] 3 Report the patch to Git for Windows: `upstream.patch` with `upstream-commit.txt` (written
      2026-12-22 against `bc7d710cfd`, without the `.uncskip` marker). OP sends it and adds the
      `Signed-off-by` line. Their `AGENTS.md` asks for a `Co-authored-by` line that names the AI
      model; ours says `agent`.
- [ ] 4 Once a release has it: drop the patch and give the prompt another way to detect it
