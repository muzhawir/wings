---
name: commit-squash
description: Summarize a branch's commit history into a single squash-merge commit message in the Linux kernel maintainer style. Use when squash-merging a branch into the default branch, or preparing the squash message of a GitHub pull request or GitLab merge request, and multiple existing commit messages need to be distilled into one.
disable-model-invocation: true
license: MIT
metadata:
    version: "1.0.0"
    author: "https://github.com/muzhawir"
    reference: "https://docs.kernel.org/process/submitting-patches.html, https://docs.kernel.org/process/maintainer-tip.html"
    updated-at: "2026-12-30"
---

# Squash Commit Message Rules

The squash message is what the kernel calls the permanent changelog: the only message of the branch that reaches the default branch, read by
people who never saw the branch or its pull request (merge request on GitLab). Write it as one ordinary commit that covers the whole branch.
**Never** concatenate commit messages.

You **must** first read the `commit` skill (`../commit/SKILL.md`) and follow all of it, including its deliberate deviations and its Platform
table. This file adds only what is specific to a branch.

Run it on the branch, before the pull request is squash-merged. `<base>` below is the default branch:
`git symbolic-ref --short refs/remotes/origin/HEAD` prints it as `origin/<base>`.

## Gather

- If `<base>` was ever merged into the branch, update the local `<base>` first (`git pull --ff-only` on it): otherwise the commits merged in
  from a newer `<base>` show up in the log as the branch's own.
- Read every commit's title and body, never titles alone: `git log --reverse --format='%h %s%n%n%b' <base>..HEAD`.
- Verify every claim against the diff itself (`git diff <base>...HEAD`; `--stat` only locates the files) and drop what the diff does not
  show.

## Describe the branch

Follow Describe your changes in `commit`, for the branch as a whole:

- **Describe the final diff, not the path to it**, with the complete description and justification. State the problem the branch solves, not
  the problem of its first commit.
- Merge multi-commit work (a feature and its follow-ups, a change and its later fix) into one item.
- Drop what the final diff no longer shows (bugs introduced and fixed in the branch, reverted work), trivial commits (formatting,
  whitespace, typos), and unsupported claims.
- Keep the numbers, trade-offs, searchable symptoms, and diagrams of the branch commits that still hold for the final diff.
- Branch SHAs vanish with the squash: cite only commits on `<base>`.

## Subject line and body

- **Subject:** the subject rule of `commit`, covering every core change of the branch. On GitHub at most 68 characters, because it appends
  ` (#<PR>)`; elsewhere the usual limit.
- **Body:** the multi-change body of `commit`, or its ordinary body when the branch holds one logical change.

## Tags

In the order and form of `commit`:

- Keep a `Fixes:` tag only if it points to a commit on `<base>`.
- Keep each distinct `Reported-by:`, `Originally-by:`, `Suggested-by:`, `Cc:`, `Link:`, `Changelog:`, and `Co-Authored-By:` once, with a
  `Reported-by:` still followed by its `Closes:` or `Link:`. Renumber numbered links (`# [1]`) to match the new prose.
- Keep `Tested-by:`, `Reviewed-by:`, and `Acked-by:` only when they were given for the branch as it now stands: a later substantial change
  voids them. Say before the message which ones you dropped.
- Collect every issue the branch commits close, in any wording. This lists the candidate lines; judge each by the platform's closing words:
  `git log <base>..HEAD --format=%B | grep -iE '\b(clos(e[sd]?|ing)|fix(e[sd]|ing)?|resolv(e[sd]?|ing)|implement(s|ed|ing)?)\b.*(#|/(issues|work_items)/)[0-9]+'`.
  Add those the user names as resolved by the branch. Write each once as a `Closes:` tag, in ascending order.
  - Confirm that each is an issue of this repository. On GitHub, `gh issue view <N> --json url --jq .url` must print a URL with `/issues/`: a
    pull request number also resolves, with exit 0, but its URL holds `/pull/`; drop it. On GitLab, `glab issue view <N>` finds issues only.
  - Drop one whose fix the final diff no longer holds (e.g. reverted in the branch), and say so before the message. On GitLab, add that the
    merge still closes it, because GitLab also reads the branch commits: the user must reopen it afterwards.

## Output

Reply in English by default; when the user asks for or writes in another language, reply in that one. The squash message itself stays in
English. Return ONLY the message in one `txt` code block, with no commentary except the lines before the message that this file or
`commit` asks for. When the message holds a Mermaid fence, open and close that block with four backticks, or the inner fence ends it.

The first line is the title and the rest, after the blank line, the description: two fields in GitHub's squash dialog, one squash commit
message under "Modify commit messages" on GitLab. The shape is the "Several changes" example of `commit`.
