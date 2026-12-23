# Shuttlecraft: agent roster

Which agents exist and how they do. Written by the PM only. The track record below was copied from
`~/ws/nvimos-away-team/roster.md` on 2026-12-13; nothing in it has been tested in this project yet.

- Builder and reviewer come from different model families.
- At most 4 agents at a time, any mix of builders, reviewers and spikes. The PM takes no slot.
- Free quotas are usually per day: note the failure below, retry the same model after 24 hours.
- Two failures on one model: next model in the list, with a row in the delegation log.

## Console eligibility: frugal models only (2026-12-20)

Only Free/unlimited and cheap-token $100 per month OpenCode Go models are enabled in
the console (5 of 40 on). Every other model is disabled and would fail anyway: do
not pick it. GLM-5.3 ($200 tier) is excluded: high limit, expensive tokens.
Details and reasons: `~/ws/nvimos-away-team/roster.md`, "Console eligibility".

- Enabled, the only candidates: `opencode-go/beam-contributor`,
  `opencode-go/iceman-contributor-free`, `opencode-go/subq-savant-1.4-free`,
  `opencode-go/deepseek-v4.1-flash`, `opencode-go/hy4-flash`.
- Disabled, ineligible in the table below:
  - `opencode/deepseek-v4.1-flash-free`, `opencode/muse-ember-1.1-free`: free-tier
    `opencode/*` models are barred (D58); Muse Ember is also a $60 tier model.
  - `vibe -p`: Vibe budget exhausted; route retired.
  - `google/gemini-3-flash-preview`, `google/gemini-flash-latest`,
    `google/gemini-3.5-flash-lite`: direct Google provider, barred (D58).
  - Claude subagent, Haiku, `ask-gemini`, `ask-claude`: not OpenCode Go models; not
    affected by the console, but ranked down as one-shot helpers.

## Active

None.

## Available

| agent | good for | watch out |
|---|---|---|
| Claude subagent (Agent tool of the PM session) | building: file tools, shell, full context of the prompt | same family as a Claude PM, so not as its reviewer; uses the session's 5-hour limit |
| Haiku, low effort: `claude -p --model haiku --effort low` (owner, 2026-12-13) | small, well-described jobs: checks, measurements, one-file edits | untested here; same family as a Claude PM, so not as its reviewer; uses the same 5-hour limit; start it in the lane's worktree |
| `vibe -p` (Mistral) | building; fast and follows the spec | set `VIBE_CWD` (there is no `--cwd`); slipped on the no-heredoc rule, so repeat it at the end of the prompt |
| `opencode/deepseek-v4.1-flash-free` | reviews, Windows knowledge | verbose; daily quota |
| `opencode/muse-ember-1.1-free` | reviews (failure and recovery), fixing | proposes cutting scope |
| `google/gemini-3-flash-preview` (opencode) | a quick second look | repeats settled findings; 20 requests a day |
| `ask-gemini`, `ask-claude` | one question or one diff | single turn, no file tools |

Not for unattended edits: `google/gemini-flash-latest` (stalled, wrong folder) and
`google/gemini-3.5-flash-lite` (dropped sections, ignored an instruction).

## Quota incidents

| date | agent | error | retry |
|---|---|---|---|

## Notes

Append one line per finished lane: what the agent did well, what the review caught.
