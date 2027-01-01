---
name: requesting-code-review
description: Use when completing tasks, implementing major features, or before merging to verify work meets requirements
mode: subagent
tools:
  read: true
  grep: false
  webfetch: false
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

**Executing a plan?** superpowers:subagent-driven-development reviews each task with its own task reviewer, and both it and superpowers:executing-plans end with one whole-branch review using the `reviewer` subagent. Follow their review steps; don't add a review of your own after each task.

## How to Request

**1. Get git SHAs:**
```bash
BASE_SHA=$(git rev-parse HEAD~1)  # or: git merge-base origin/main HEAD
HEAD_SHA=$(git rev-parse HEAD)
```

**2. Dispatch code reviewer subagent:**

Use the `reviewer` subagent with the following context:

```markdown
## Review Request

**Description:** [DESCRIPTION] - Brief summary of what you built
**Requirements:** [PLAN_OR_REQUIREMENTS] - What it should do
**Base SHA:** [BASE_SHA] - Starting commit
**Head SHA:** [HEAD_SHA] - Ending commit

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

## Integration Notes

The `reviewer` subagent is configured in OpenCode's global agents at `~/.config/opencode/agents/reviewer.md` with read-only permissions. It is invoked via the `subagent` tool with the context above.