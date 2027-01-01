---
name: git-pull-request
description: Create or update a GitHub pull request or GitLab merge request with `gh` or `glab`, distilling all commits of the branch into one title and description in the Linux kernel maintainer style, ready to become the squash commit on the default branch. Use when the user asks to open, create, draft, update, or merge a pull request (PR) or merge request (MR), or to squash a branch into one message.
license: MIT
metadata:
    version: "2.4.0"
    author: "https://github.com/muzhawir"
    reference: "https://docs.kernel.org/process/submitting-patches.html, https://docs.kernel.org/process/maintainer-tip.html"
    updated-at: "2027-01-01"
---

# Pull Request Rules

The pull request (merge request on GitLab) is squash-merged, and its message becomes the commit message. That message is what the kernel calls
the permanent changelog: the only message of the branch that reaches the default branch, read by people and agents who never saw the branch or
its pull request. Write it as one ordinary commit that covers the whole branch. **Never** concatenate commit messages.

The user reviews the pull request on the platform and merges it there with the button. The message must come out right without any editing, so
the same text is written twice: unwrapped as the description, for the page, and wrapped at 120 columns as the message of the pull request's
only commit, which the button takes over unchanged.

You **must** first read the `git-commit` skill (`../git-commit/SKILL.md`) and follow all of its message rules, including its deliberate
deviations and its Platform table. This file adds only what is specific to a branch and its pull request. A project that merges without
squashing gets the same pull request; only the squash settings below do not apply.

- `<base>` is the branch the pull request targets: the default branch of the receiving repository, unless the user names another.
- `<remote>` is the remote of that repository: `origin`, or `upstream` in a fork.
- `<branch>` is the user's work branch, with any number of commits. This skill never changes or pushes it.
- `pr/<branch>` is the branch of the pull request, which belongs to this skill. It holds exactly one commit: the files of `<branch>` with the
  final message.

## What the request allows

Asking for a pull request allows you to push `pr/<branch>` and to create or update its pull request, without asking again. Replacing the commit
on `pr/<branch>` needs a force-push: it is allowed on that branch only, and only with the lease shown below. Nothing else is allowed: never
force-push or push another branch, commit the user's unfinished work, enable auto-merge, close, or change a repository setting. Merge only when
the user asks for that as well (see Merge). Asked only for the message? Push and create nothing (see Output).

## Check first

1. **Platform and tool.** Find the platform as `git-commit` describes, then use its tool: `gh` on GitHub, `glab` on GitLab. Check the login
   with `gh auth status` or `glab auth status`. Tool missing, not logged in, or another platform? Never install it or log in yourself: write
   the message, return it for the user to paste (see Output), and say what was missing.
2. **Branch.** `git fetch <remote>`, then `git status -sb`. Stop and ask when HEAD is detached, on `<base>`, or on a `pr/` branch, when the
   branch has no commit that `<remote>/<base>` lacks, or when changes that seem to belong to the branch are not committed: they would be
   missing from the pull request.
3. **Existing pull request.** `gh pr list --head pr/<branch> --state all --json number,state,url,title,body,author,baseRefName`, or
   `glab mr list --source-branch pr/<branch> --all`. An open one is updated, never duplicated. A merged or closed one is left alone; ask before
   opening another from the same branch. Look for an open one from `<branch>` itself as well: update only its title and description, and tell
   the user that the button will join the messages of its commits unless you merge it (see Merge).
4. **Nothing secret.** Look through `git diff <remote>/<base>...HEAD` for secrets and personal data. Found any? Stop before the push and tell
   the user. This skill does not publish the commits of `<branch>`, so a secret that a later commit removed stays on this machine, unless the
   user pushed the branch.

## Gather

- Read every commit's title and body, never titles alone: `git log --reverse --format='%h %s%n%n%b' <remote>/<base>..HEAD`.
- Verify every claim against the diff itself (`git diff <remote>/<base>...HEAD`; `--stat` only locates the files) and drop what the diff does
  not show.
- When updating, read the current title and description as well. Rewrite them for the branch as it now stands, and keep what a person added and
  the diff still supports.

## Describe the branch

Follow Describe your changes in `git-commit`, for the branch as a whole:

- **Describe the final diff, not the path to it**, with the complete description and justification. State the problem the branch solves, not
  the problem of its first commit.
- Merge multi-commit work (a feature and its follow-ups, a change and its later fix) into one item.
- Drop what the final diff no longer shows (bugs introduced and fixed in the branch, reverted work), trivial commits (formatting,
  whitespace, typos), and unsupported claims.
- Keep the numbers, trade-offs, searchable symptoms, and diagrams of the branch commits that still hold for the final diff.
- Branch SHAs vanish with the squash: cite only commits on `<base>`.

## Title and description

- **Title:** the subject line of `git-commit`, covering every core change of the branch. On GitHub at most 68 characters, because it appends
  ` (#<PR>)`; elsewhere the usual limit.
- **Description:** the multi-change body of `git-commit`, or its ordinary body when the branch holds one logical change, then the tags. Same
  format, Mermaid where a diagram helps. It never repeats the title: the platform already puts that on the first line.
- **No line breaks inside a paragraph or bullet**, however long: each is one line. GitHub shows every line break of a description, so text
  wrapped at 120 columns looks broken on the page. Only the commit is wrapped (see Create or update).
- **Permanent content only.** Test results, screenshots, checklists, and questions for reviewers would end up in the history of `<base>`. When
  the user gives such notes, or the project's pull request template asks for them, post them as a comment on the pull request.
- **Platform syntax:** the description is rendered and acted on, which a commit message is not. Put a word that starts with `@`, such as
  `@spec`, in backticks, or it mentions the account of that name. On GitLab, never start a line with `/`: it can run as a quick action.

## Tags

In the order and form of `git-commit`:

- Keep a `Fixes:` tag only if it points to a commit on `<base>`.
- Keep each distinct `Reported-by:`, `Originally-by:`, `Suggested-by:`, `Cc:`, `Link:`, `Changelog:`, and `Co-Authored-By:` once, with a
  `Reported-by:` still followed by its `Closes:` or `Link:`. Renumber numbered links (`# [1]`) to match the new prose.
- Add a `Co-Authored-By:` for everyone else who wrote a commit of the branch (`git log --format='%an <%ae>' <remote>/<base>..HEAD | sort -u`):
  the single commit no longer names them. They already published that name and address in the history, so this needs no permission.
- Keep `Tested-by:`, `Reviewed-by:`, and `Acked-by:` only when they were given for the branch as it now stands: a later substantial change
  voids them. Report which ones you dropped.
- Collect every issue the branch commits close, in any wording. This lists the candidate lines; judge each by the platform's closing words:
  `git log <remote>/<base>..HEAD --format=%B | grep -iE '\b(clos(e[sd]?|ing)|fix(e[sd]|ing)?|resolv(e[sd]?|ing)|implement(s|ed|ing)?)\b.*(#|/(issues|work_items)/)[0-9]+'`.
  Add those the user names as resolved by the branch. Write each once as a `Closes:` tag, in ascending order.
  - Confirm that each is an issue of this repository. On GitHub, `gh issue view <N> --json url --jq .url` must print a URL with `/issues/`: a
    pull request number also resolves, with exit 0, but its URL holds `/pull/`; drop it. On GitLab, `glab issue view <N>` finds issues only.
  - Drop one whose fix the final diff no longer holds (e.g. reverted in the branch), and report it.

## Create or update

Keep the files below outside the repository.

1. **Message.** Write the description, without the title, to `<description>`. Wrap it with the script in this skill's folder, never by hand:
   `elixir scripts/wrap.exs <description> <body>`. It leaves code fences, indented code, and tags whole. `<message>` is the title, a blank line,
   and `<body>`.
2. **Commit.** Build the single commit from the files of `<branch>`, without touching the working tree, and check that they are the same:

   ```sh
   commit=$(git commit-tree "HEAD^{tree}" -p "$(git merge-base <remote>/<base> HEAD)" -S -F <message>)
   git diff --quiet HEAD "$commit"
   ```

   `-S` signs it, because this command ignores `commit.gpgSign`; leave it out only where that setting is not true.
3. **Push,** to `origin`, also in a fork:
   - No open pull request: `git push origin "$commit:refs/heads/pr/<branch>"`. Rejected? An older `pr/<branch>` is still there: stop and ask.
   - Open pull request: the local branch `pr/<branch>` records what you pushed last, and the lease refuses the push when the remote holds
     anything else, such as a suggestion that was committed on the web:
     `git push --force-with-lease="refs/heads/pr/<branch>:$(git rev-parse pr/<branch>)" origin "$commit:refs/heads/pr/<branch>"`.
     Rejected, or no such local branch? Stop and report what the remote holds. Never use `--force`, or a lease on a value just read from the
     remote.

   Then record it: `git branch -f pr/<branch> "$commit"`.
4. **Pull request.** Create or update it with the same title and `<description>`:

|         | GitHub                                                                                     | GitLab                                                                                                                       |
| ------- | ------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------- |
| Create  | `gh pr create --base <base> --head pr/<branch> --title <title> --body-file <description>`  | `glab mr create --target-branch <base> --source-branch pr/<branch> --title <title> --description-file <description> --yes`   |
| Update  | `gh pr edit <N> --title <title> --body-file <description>`                                 | `glab mr update <N> --title <title> --description-file <description> --yes`                                                  |
| Comment | `gh pr comment <N> --body-file <file>`                                                     | `glab mr note create <N> --resolvable=false --message <text>`                                                                |

- **Assignee:** the account that is logged in. Add `--assignee @me` to `gh pr create`, or `--assignee <username>` to `glab mr create`, with
  the name from `glab api user`. When updating, add it only if nobody is assigned: `gh pr edit --add-assignee @me`, or
  `glab mr update --assignee <username>`.
- **Labels:** list them with `gh label list --limit 200` or `glab label list --per-page 100`, and add those whose name and description fit the
  main purpose of the branch, as similar merged pull requests use them: `--label <name>`, or `--add-label <name>` for `gh pr edit`. Usually
  one is enough. None fits? Add none and say so. Never create a label, and never remove one that a person added.
- No permission to assign or label, as is common in a fork? Create the pull request without them and report it.
- Open it ready for review; add `--draft` only when the user asks for a draft.
- When an option is refused, read the command's `--help`: the installed version may differ.
- In a fork, `gh pr create` needs `--head <user>:pr/<branch>`, and `glab mr create` also needs `--repo <receiving project>` and
  `--head <fork>`.
- Read the result back (`gh pr view <N> --json url,title,body,commits,assignees,labels`, `glab mr view <N> --output json`) and compare it with
  what you wrote. It holds exactly one commit.

### Squash settings

The button takes over the message of the single commit only with the right setting. Check after creating:

- **GitHub:** `gh api repos/{owner}/{repo} --jq .squash_merge_commit_message` must print `COMMIT_MESSAGES`, which is the default ("Default
  message", or "Pull request title and commit details", in the settings). `PR_BODY` wraps the description to 72 columns and splits long tags,
  and `BLANK` drops the message.
- **GitLab:** `glab api projects/:id` must show `%{first_multiline_commit}` as the `squash_commit_template`. Empty means the title only.

Different, or not visible to this account? Tell the user what to set and what the button does until then. Changing it affects everyone in the
repository, so do it only when the user asks.

## Merge

Usually the user merges with the button. Do it yourself only when they ask. It cannot be undone on a shared branch, so check first:

1. **It is complete:** `git diff --quiet <branch> pr/<branch>` succeeds, and the title and description on the platform match the message of the
   commit. Update the pull request first if they do not.
2. **It may be merged:** every check has passed (`gh pr checks <N>`, `glab ci status`), required reviews are given, and there is no conflict.
   Otherwise stop and report it; never bypass a requirement (`--admin`) or leave the merge to a later moment (`--auto`, `--auto-merge`).

Then merge with the wrapped message, whatever the squash settings are. `<sha>` is the full SHA of the head commit you checked, so a later push
stops the merge:

- **GitHub:** `gh pr merge <N> --squash --subject "<title> (#<N>)" --body-file <body> --match-head-commit <sha>`. GitHub does not add the
  number to a subject you pass.
- **GitLab:** `glab mr merge <N> --squash --squash-message "$(cat <message>)" --sha <sha> --auto-merge=false --yes`.

Keep the branches unless the user asks to delete them. Then `git fetch <remote>` and compare the message of the new commit on `<remote>/<base>`
(`git log -1 --format=%B <commit>`) with the one you passed. Report the commit and any difference; never rewrite `<base>` to correct it.

## Output

Reply in English by default; when the user asks for or writes in another language, reply in that one. The title and description stay in
English.

After creating or updating, report the URL, whether it was created or updated, the title, the assignee, the labels, and whatever these rules
ask you to report. When the setting is right, say that the button needs no editing. Say also that later commits on `<branch>`, and edits of the
description on the web, reach the commit only when the user asks you to update the pull request. After merging, report the commit on `<base>`.

When only the message is wanted, or the tool cannot be used, return the title in one `txt` code block and the description in another. When the
description holds a Mermaid fence, open and close its block with four backticks, or the inner fence ends it.
