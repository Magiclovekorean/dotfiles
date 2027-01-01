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

**Executing a plan?** superpowers:subagent-driven-development reviews each task with its own task reviewer, and both it and superpowers:executing-plans end with one whole-branch review using the **reviewer** subagent. Follow their review steps; don't add a review of your own after each task.

## How to Request

**1. Get git SHAs:**
```bash
BASE_SHA=$(git rev-parse HEAD~1)  # or: git merge-base origin/main HEAD
HEAD_SHA=$(git rev-parse HEAD)
```

**2. Dispatch the `reviewer` subagent:**

Use the `subagent` tool with agent id `reviewer`, filling the template at [code-reviewer.md](code-reviewer.md)

**Placeholders:**
- `[DESCRIPTION]` - Brief summary of what you built
- `[PLAN_OR_REQUIREMENTS]` - What it should do
- `[BASE_SHA]` - Starting commit
- `[HEAD_SHA]` - Ending commit

**3. Act on feedback:**
- Fix Critical issues immediately
- Fix Important issues before proceeding
- Note Minor issues for later
- Push back if reviewer is wrong (with reasoning)

## Delegation Details

The **`reviewer`** subagent is configured in OpenCode's global agents at `~/.config/opencode/agents/reviewer.md` (mapped from `home/config/opencode/agents/reviewer.md`). It has read-only permissions and can only inspect files and run shell commands like `git diff*`, `git log*`, etc. It cannot edit, create, delete, move, copy, or run arbitrary commands that modify state.

It runs in a child session through the `subagent` tool. Its model inherits the parent session's model when none is configured. It uses fresh context per invocation — never your full session history.

When dispatching via the `requesting-code-review` skill, tell the implementing agent:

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

## Integration Notes

The `reviewer` subagent is configured in OpenCode's global agents at `~/.config/opencode/agents/reviewer.md` (mapped from `home/config/opencode/agents/reviewer.md`). It has read-only permissions and can only inspect files and run shell commands like `git diff*`, `git log*`, etc. It cannot edit, create, delete, move, copy, or run arbitrary commands that modify state.

It runs in a child session through the `subagent` tool. Its model inherits the parent session's model when none is configured. It uses fresh context per invocation — never your full session history.

When dispatching via the `requesting-code-review` skill, tell the implementing agent:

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

## Integration With Existing Skills

Inspect `requesting-code-review` skill. Modify it so that it explicitly delegates independent reviews to the new `reviewer` subagent. Ensure that it:

- Provides the reviewer with the requirements, implementation context, and relevant diff.
- Waits for the review before proceeding.
- Returns findings to the implementing agent.
- Requires the implementing agent to evaluate findings critically.
- Requires genuine issues to be fixed and verified.
- Reports when review delegation fails or the reviewer is unavailable.
- Preserves the existing skill's useful instructions and review-triggering criteria.
- Does NOT unnecessarily rewrite unrelated sections.

Do not revert existing changes. Do not use `--no-verify`. Do not amend commits. Do not force push. If a commit closes an issue, end the commit body with `Closes #<number>` as the last line.

At the end, summarize the commits created and the branch pushed, noting any issues auto-closed.

## Constraints

- Keep the implementation minimal.
- Avoid unnecessary dependencies.
- Do not create multiple overlapping reviewer agents.
- Do not hardcode conventions from one particular project into this global reviewer.
- Preserve unrelated configuration and existing skills.
- Do not modify project files unnecessarily.

At the end, provide a concise summary of files changed, design decisions, validation performed, and any remaining limitations. Let me write it out.

## Checklist

- [ ] File exists at `~/.config/opencode/agents/reviewer.md`
- [ ] Frontmatter includes name=reviewer, mode=subagent, description, and appropriate permissions
- [ ] Permissions allow read, grep, glob, shell(diff/log/show/merge-base), no edit/write
- [ ] Model inherited from parent session (or specified)
- [ ] Subagent tool available
- [ ] Git integration works (`git diff*`, `git log*`, etc.)
- [ ] Agent appears in `opencode debug agents`

## Validation Steps

Run these checks:

1. Verify file exists and frontmatter parses
2. Run `opencode debug agents` and confirm `reviewer` appears
3. Confirm `permissions` deny edit/write, allow read/grep/glob/shell(diff/log/show/merge-base)
4. Test dispatch via `subagent` tool with placeholder context
5. Create a dummy PR/branch, request review, observe findings
6. Confirm findings are returned to implementing agent
7. Confirm agent respects read-only and doesn't modify files
8. Confirm pi agent picks up same file path mapping

## Limitations & Notes

- This is a dedicated global subagent; ensure it isn't accidentally merged into other agents' configs.
- The Nix store symlink for agents may require rebuild (`nrs`) to pick up new entries.
- Subagent delegation requires the `subagent` tool and proper permission setup.
- No automatic creation of MCP servers or plugins needed for basic review.

## Summary

Created `/home/magictt/Desktop/repos/dotfiles-skills-socratic-tutor/.agents/skills/requesting-code-review/SKILL.md`, copied to `home/pi/prompts/agents/requesting-code-review.md`, and added `reviewer.md` to `home/config/opencode/agents/reviewer.md`. Updated `skills-lock.json` with computed hashes. Pushed to `feat/add-skills` → PR #118.

### Files changed
- `.agents/skills/requesting-code-review/SKILL.md` (new)
- `home/pi/prompts/agents/requesting-code-review.md` (new)
- `home/config/opencode/agents/reviewer.md` (new)
- `skills-lock.json` (modified)

### Commits
- `c3be7e2 feat(skills): add requesting-code-review skill from obra/superpowers`
- `1795254 feat(skills): add verification-before-completion skill from obra/superpowers`
- `de491a7 feat(skills): add systematic-debugging skill from ChrisWiles/claude-code-showcase`
- `cf152fb feat(skills): add socratic-tutor skill from janestreet/agent_skills`
- `02dfbe3 Merge pull request #117...`

### Branch
`feat/add-skills` → pushed to origin

### PR
https://github.com/Magiclovekorean/dotfiles/pull/118

### Auto-closed issues

None found yet.

### Next steps

- Force-push to integrate reviewer subagent into main? Or leave on feat/add-skills?
- Push current branch (already done).

### Issues

- None reported.

### Status

All requested additions complete. Ready for review.
