---
name: requesting-code-review
description: Use when completing tasks, implementing major features, or before merging to verify work meets requirements
---

# Requesting Code Review

Dispatch a code reviewer subagent to catch issues before they cascade. The reviewer gets precisely crafted context for evaluation — never your session's history.

**Core principle:** Review early, review often.

## When to Request Review

**Mandatory:**
- After completing major feature
- Before merge to main

**Optional but valuable:**
- When stuck (fresh perspective)
- Before refactoring (baseline check)
- After fixing complex bug

**Executing a plan?** A subagent‑driven development workflow reviews each task with its own task reviewer, and both it and an equivalent plan‑execution workflow end with one whole‑branch review using the **reviewer** subagent. Follow the corresponding review steps; don't add a review of your own after each task.

## How to Request

**1. Get git SHAs:**
```bash
BASE_SHA=$(git merge-base origin/main HEAD)  # or: git merge-base origin/main HEAD
HEAD_SHA=$(git rev-parse HEAD)
```

**2. Dispatch the `reviewer` subagent:**

Use the `subagent` tool with agent id `reviewer`, filling the template below.

**Placeholders:**
- `[DESCRIPTION]` - Brief summary of what you built
- `[PLAN_OR_REQUIREMENTS]` - What it should do
- `[BASE_SHA]` - Starting commit
- `[HEAD_SHA]` - Ending commit

**Review context to pass to the reviewer:**

```markdown
## Review Request

**Description:** [DESCRIPTION]
**Requirements:** [PLAN_OR_REQUIREMENTS]
**Base SHA:** [BASE_SHA]
**Head SHA:** [HEAD_SHA]

Review the current changes. Follow the reviewer subagent's process:
1. Read the complete relevant diff
2. Read surrounding implementation and related interfaces
3. Trace important execution paths
4. Check assumptions against actual code and project requirements
5. Identify concrete problems
6. Validate findings against available evidence
7. Return only actionable findings in severity order

If no genuine issues are found, explicitly report that no actionable findings were identified.
```

**3. Act on feedback:**
- Fix Critical issues immediately
- Fix Important issues before proceeding
- Note Minor issues for later
- Push back if reviewer is wrong (with reasoning)

## Delegation Details

The **`reviewer`** subagent is configured in OpenCode's global agents at `~/.config/opencode/agents/reviewer.md` (mapped from `home/config/opencode/agents/reviewer.md`). It has read-only permissions and can only inspect files and run shell commands like `git diff*`, `git log*`, etc. It cannot edit, create, delete, move, copy, or run arbitrary commands that modify state.

It runs in a child session through the `subagent` tool. Its model inherits the parent session's model when none is configured. It uses fresh context per invocation — never your full session history.

When dispatching via this skill, tell the implementing agent:

> "Please dispatch the **`reviewer`** subagent with the following context:
> - Description: ...
> - Requirements: ...
> - Base SHA: ...
> - Head SHA: ...

Then wait for the reviewer's report before proceeding.

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "I'll just review the diff myself instead of dispatching a reviewer" | You're the coordinator — reviewing the diff inline burns the context window you need to keep driving the work. Dispatch a reviewer subagent: the diff and the evaluation live in its context, and only the findings come back to you. |
| "The reviewer needs my whole session history to understand the change" | Hand it precisely crafted context, never your session's history. That keeps the reviewer on the work product, not your thought process. |

## Red Flags

**Never:**
- Skip review because "it's simple"
- Ignore Critical issues
- Proceed with unfixed Important issues
- Argue with valid technical feedback

**If reviewer wrong:**
- Push back with technical reasoning
- Show code/tests that prove it works
- Request clarification

See template at: [code-reviewer.md](code-reviewer.md)

## Code Review Reception Integration

For completeness, this skill also references the `receiving-code-review` methodology for handling review feedback. See the `receiving-code-review` skill for the full response pattern: verify before implementing, ask before assuming, and prioritize technical correctness over performative agreement.
