---
name: git-commit
description: Write Git commit messages in the Linux kernel maintainer style and create the commits. Use when the user asks to commit, or to create, draft, or improve a commit message. `/git-commit` makes one commit for the task; `/git-commit atomic` makes atomic commits, one per logical change.
license: MIT
metadata:
    version: "2.0.0"
    author: "https://github.com/muzhawir"
    reference: "https://docs.kernel.org/process/submitting-patches.html, https://docs.kernel.org/process/maintainer-tip.html"
    updated-at: "2027-01-01"
---

# Commit Message Rules

These rules follow two kernel documents. Where this file is silent or unclear, do what they say; the only differences are the deliberate
ones below.

- "Submitting patches" (https://docs.kernel.org/process/submitting-patches.html): the content and format of a message.
- "The tip tree handbook" (https://docs.kernel.org/process/maintainer-tip.html): the changelog structure, function references, and tag order.

## Deliberate deviations

Pull requests (merge requests on GitLab) are squash-merged into the default branch, with their title and description as the commit message.
Therefore:

- **Body width:** 120 columns instead of 75.
- **One commit per task by default**, against "Separate your changes": only the pull request's message (`/git-pull-request`) reaches the
  default branch, and branch commits are its source material. `/git-commit atomic` follows the kernel's rule.
- **Atomic commits are not built one by one**, against the rule that the kernel builds and runs after each patch: only the squash message's
  commit reaches the default branch, where `git bisect` runs.
- **Platform tags:** where GitHub or GitLab acts on a tag, use the form it recognizes (see Platform); every other tag keeps its kernel form.
  `Co-Authored-By:`, placed last, therefore replaces `Co-developed-by:`.
- **Diagrams** are Mermaid code fences instead of aligned text tables: most readers of the history are agents, and each Mermaid line names its
  actors, where a table depends on exact spacing.
- **Functions** are written `Module.name/arity`, the Elixir form, instead of `name()`.
- **No `Signed-off-by:`:** it certifies the Developer Certificate of Origin, which only the user can do. If the user wants one, they add it
  themselves.
- **Lowercase summary phrase**, as in the examples of "Submitting patches" (`ext2: improve scalability of bitmap searching`); the tip tree
  starts it with an uppercase letter.
- **Nothing that only serves patch mail:** no `[PATCH]` prefix, `From:` line, `---` section, `base-commit:`, or `Cc: stable`.

## Platform

Before writing a tag or an issue number, find out where the repository that receives the change is hosted: `git remote get-url origin`, or
the `upstream` remote in a fork. `#N` always means an issue of that repository. For an SSH alias, `ssh -G <host>` prints the real host name.
For a self-hosted domain, look at the project itself (e.g. `.gitlab-ci.yml`, `.github/`, links in the README). Not settled? Use the last
column.

|                                | GitHub                              | GitLab                                                    | Other or unknown       |
| ------------------------------ | ----------------------------------- | --------------------------------------------------------- | ---------------------- |
| Issue the change resolves      | `Closes: #<N>`                      | `Closes: #<N>`                                            | `Closes: <issue url>`  |
| Read an issue                  | `gh issue view <N>`                 | `glab issue view <N>`                                     | its web page           |
| Words that close an issue      | close, fix, resolve                 | also implement, and every `-ing` form                     | assume GitLab's        |
| `Closes:` in a branch commit   | closes nothing after a squash merge | closes the issue on merge, even when squashed             | assume it closes       |
| Co-author                      | `Co-Authored-By:`                   | `Co-Authored-By:`                                         | `Co-Authored-By:`      |
| Changelog entry                | none                                | `Changelog: <type>`, only if the project's history has it | none                   |

## Modes

Pick the mode from the arguments:

- **Single** (default: no argument, or a request for one commit): one commit holding every change of the task.
- **Atomic** (`atomic`, or a request for atomic commits or to split the work): one commit per logical change.

One message for a whole branch, as the title and description of its pull request, is the job of the `git-pull-request` skill, which builds on
this one.

In both modes, commit only the task's files: never fold in the user's unfinished work, another session's files, or anything the task does not
concern. Stage by path, never with `git add -A` or `git add .` while the tree holds such files.

## Describe your changes

Write these as separate unlabeled paragraphs, in this order. A trivial change needs one sentence; the body is never empty.

1. **Problem.** Every change, from a one-line fix to a large feature, has a problem that motivated it. Give the context needed to understand
   it, and convince the reader that it is worth fixing.
2. **User-visible impact.** What users see (a crash, an error, wrong data, a refused action, a slow page) and what provokes it. Found by review
   or audit? Describe the impact it can have; the finding itself is not the reason.
3. **Numbers and trade-offs.** Back every claim about performance, memory, or size with numbers, and name the costs that are not obvious (e.g.
   memory for speed). Skip when there are none.
4. **Solution.** What the change does, in technical detail and plain English, so a reviewer can check the code against it.

How to write them:

- **Imperative mood**, as if giving orders to the codebase: "make xyzzy do frotz", not "This commit makes xyzzy do frotz", "I changed xyzzy",
  "we change", or "let's change". Describe the old behavior in the present or past tense.
- **Facts, not a story.** Do not impersonate the code or narrate its execution: "the worker is canceled", not "we then cancel the worker".
- **Self-contained.** It makes sense to a competent reader who has long forgotten the discussion, and explains **why** the change was made. A
  link supplements the explanation, never replaces it: summarize its relevant points.
- **Permanent content only.** Leave out what matters only today (the prompting chat or request, test results, earlier drafts or versions);
  notes for reviewers belong in a comment on the pull request.
- **Succinct as well as descriptive.** A description that grows long is a sign that the change should be split.

### References in the text

- **A commit:** `commit <12-char-sha> ("<subject>")`, never a bare SHA. Put the commit that introduced the bug in a `Fixes:` tag instead and
  keep the prose about the problem: "The recent replacement of foo with bar left foo unused. Remove it."
- **A web page:** a `Link:` tag. Open it first to check that it works and is relevant. To cite it from the prose, write `[1]` in the text and
  `Link: <url> # [1]` in the tags.
- **Documentation:** its URLs often break, so state the relevant point in the message and prefer a versioned URL.
- **An issue:** never write a closing word (see Platform), in any form, before an issue number or URL in the prose, e.g. "fixed #N" or even
  "does not fix #N": the platform closes the issue.

## Separate your changes

A logical change is one that a reviewer can easily understand and verify, justified on its own merits. A bug fix and a performance
improvement are two, and so are an API update and the code that starts using it. A single change made across many files is one.

### Single mode

- One logical change: the ordinary body (see Describe your changes).
- Several: the multi-change body (see Multi-change body), with a subject that covers every core change (see Subject line).

### Atomic mode

Split the finished work along the files and hunks as they stand; never edit code to make a split possible.

1. **Precondition.** The final state has passed the project's full test suite and every other check it requires (`mix precommit` where the
   project defines it, otherwise e.g. `mix compile --warnings-as-errors`, `mix format --check-formatted`, `mix credo`, `mix test`), with no
   edit since. If not, run them first; never split untested work.
2. **Start from an empty index** (`git diff --cached --quiet`). If something is staged that is not yours, stop and ask.
3. **Record the tested tree:** stage every task file, run `git write-tree`, keep the hash, then `git reset -q` (this empties the index only;
   the working tree stays as it is).
4. **Commit each logical change** in dependency order (a helper before its caller). When a commit needs another to be complete, say so in its
   body ("this depends on ..."). Stage a whole file by path; stage part of a file by writing its hunks to a patch file outside the repository
   and applying it with `git apply --cached`. A hunk that two changes share, or a change that cannot stand without another, goes into one
   commit with them; say why in the report.
5. **Prove nothing changed:** `git rev-parse HEAD^{tree}` must equal the recorded hash, and `git status --short` must list no task file.
   On a mismatch, stop and report it; never patch it up with another commit.
6. **Report** the matching tree hash, and that only the last commit was tested: the intermediate commits were not.

Code that moves between files moves unmodified, in a commit of its own, so the move and the edits can be reviewed apart. Where the same hunks
hold both, and in single mode, name the move and the edits separately in the body.

## Check your changes

Run the project's style and static checks before committing. A checker is a guide, not a replacement for judgment, but every violation that
remains needs a justification: give it to the user, never silence the check.

## The canonical format

```text
subsystem: summary phrase

Explanation body, wrapped at 120 columns.

Tags
```

### Subject line

- `subsystem: summary phrase`, where the subsystem is the area being changed, or `subsystem/component:` when that is more precise; never a
  file name or path. Reuse a prefix from `git log --format=%s -- <path>` before inventing one; for several subsystems, use the prefix of the
  main purpose.
- At most 70-75 characters for the whole line, stating both **what** changes and **why**.
- Imperative mood, lowercase, no trailing punctuation, never just a filename.
- Unique: the summary phrase identifies the change for good. No two commits share one.
- It covers every core change: every breaking change, the main purpose, and every other user-visible change (tiers 1–3 of the multi-change
  body). Name the purpose they share; name the parts ("x and y") only when they share none. Never name one core change and leave out another.
  When no subject within the limit can cover them, the changes are probably unrelated: suggest `/git-commit atomic`.

### Explanation body

- A blank line after the subject and between paragraphs. Wrap prose at 120 characters at most (never fall back to 72); tags, quoted output,
  and diagrams are not wrapped.
- Plain text, no Markdown except a Mermaid fence. Hyphen lists only for parallel items, continuation lines indented two spaces.
- **Function references:** `Module.name/arity`, in the subject too; a bare name is ambiguous. Write modules, files, and columns as spelled in
  code.
- **Symptoms:** quote just enough of the error or log text for someone searching for it to find the commit, never personal data or secrets.
- **Backtraces** only when the call chain matters. Keep the error and the calls that lead to it; drop timestamps, PIDs, library frames that add
  nothing, and the process state and last message, which can also hold personal data:

```text
** (exit) exited in: GenServer.call(Shop.Pricing, {:quote, 42}, 5000)
    ** (EXIT) time out
    Shop.Checkout.total/1
    ShopWeb.CartLive.handle_event/3
```

- **Diagrams** only where prose alone is hard to follow: a race, an ordering problem, a deadlock, a state machine, a flow across several
  processes. Use one small Mermaid diagram of the matching type, fence included, showing only the steps that matter. Git hosts show it as source
  in a commit message, so the prose must still state the problem and its result without it:

```mermaid
sequenceDiagram
  participant A as Checkout A
  participant DB as Database
  participant B as Checkout B
  A->>DB: read stock (1)
  B->>DB: read stock (1)
  A->>DB: write stock 0
  B->>DB: write stock 0, last item sold twice
```

### Multi-change body

A single-mode commit of several changes, and every `/git-pull-request` description that covers several, uses this shape:

- **Opening:** One or more prose paragraphs in the order of Describe your changes that alone explain the whole change. A diagram goes here,
  right after the paragraph it illustrates, never inside a bullet.
- **Changes:** Hyphen bullets, sub-bullets indented two spaces. One change per bullet, imperative, with its reason when not obvious. Concise,
  but never truncated just to shorten lines.
- **Groups:** Several areas? Group them under short plain-text headers named after the change's own areas (a module, a subsystem, a concern
  like "Import and export"); there is no fixed header list. A single area needs no header.

Readers stop early, so order groups, and bullets within a group, most important first. Each item takes the first tier it fits:

1. **Breaking changes:** Anything requiring action from whoever deploys or calls the code (a migration needing a data fix or rebuild, a
   removed or renamed stored value, a changed API or config contract, a new scheduler or queue requirement). Always the first group, headed
   `Breaking changes`, each bullet naming the required action; omitted when empty.
2. **Main purpose:** What the change exists for, as the subject names it.
3. **Other user-visible changes:** Features and fixes users notice.
4. **Internal changes:** Refactors, extracted helpers, performance work users don't see directly.
5. **Minor changes:** Tests, tooling, docs, dependency bumps, small cleanups. Always last; fold into one closing group or bullet when few.

## Tags

After a blank line at the end of the message, one per line, never wrapped, in this order. Those that name a person take `Name <email>`.

1. `Fixes: <12-char-sha> ("<subject>")` when the change fixes a bug that a specific commit introduced, even a recent or unreleased one. Name
   the commit that introduced the bug, not one that only moved the code (`git blame` often stops there). One line per commit when several
   introduced it; never for a commit you only suspect. `git log -1 --abbrev=12 --format='Fixes: %h ("%s")' <sha>` prints the line.
   Never `Fixes: #<N>`: platforms read it as a closing keyword, and the two meanings would mix.
2. `Reported-by:` for whoever found the bug, never for a feature request, followed directly by the `Closes:` of the report, or its `Link:`
   when the change fixes only part of it, unless the report is not on the web.
3. `Closes:` in the platform's form, one per issue of this repository that the change fully resolves. It is also the record
   `/git-pull-request` collects. An issue only partly addressed, or one of another repository, gets `Link: <issue url>`: `Closes:` with
   `owner/repo#N` would close it there. Never point a tag to a private tracker or an invalid URL.
4. `Originally-by:` for the author of an earlier version that the change is based on.
5. `Suggested-by:` for whoever had the idea.
6. `Tested-by:` for whoever tested the change successfully.
7. `Reviewed-by:` for whoever did a technical review and found the change ready, with no serious issue left.
8. `Acked-by:` for whoever is responsible for or affected by the code and accepts the change, without a full review. When that covers only a
   part or a role, add a suffix: `Acked-by: Name <email> # billing API`.
9. `Cc:` for an interested person who had the opportunity to comment and did not.
10. `Link: <url>` for other background on the web: a discussion, an upstream issue the change works around.
11. `Changelog: <type>` on GitLab, only where the project's history uses it, with a type found there.
12. `Co-Authored-By:` for each co-author, including any attribution your environment requires.

One tag per line and per role: never combine them (e.g. `Reported-and-tested-by:`), which breaks automated extraction.

When you commit someone else's patch, keep them as the author (`git commit --author`). If you changed their patch or message, say so in a line
of its own between the body and the tags, with a blank line on both sides: `[ handler: replace foo by bar ]`.

### Tagging people requires permission

- Credit a person only for what they actually did, and never publish an email address they have not used in public.
- Every tag that names a person needs their explicit permission for this change; an approval on GitHub or GitLab is not one. Attribution your
  environment requires for itself needs none.
- `Cc:`, `Reported-by:`, and `Suggested-by:` need no permission when the person already used that name and email address in public, e.g. in the
  commit history, and made the report or suggestion in public. Otherwise ask first.
- Drop `Tested-by:`, `Reviewed-by:`, and `Acked-by:` when the change was substantially modified after they were given, and tell the user.

## Creating the commits

- Write the message to a file outside the repository and commit with `git commit -F <file>`.
- Keep the repository's safeguards: never pass `--no-verify` or `--no-gpg-sign`, and never change git config.
- Before amending or otherwise rewriting a commit, run `git fetch` and check the branch against its upstream (`git status -sb`): never
  rewrite a commit that is already on the remote, even one you did not push yourself; add a new commit instead.
- Never push unless the user asks.
- When the user asks only to draft or improve a message, write it without committing (see Output).

## Examples

One change:

```text
api: stop batch retries from exhausting the connection pool

Batch requests intermittently failed with 502 Bad Gateway under load. Each retry held its connection for the full
30-second timeout, so the 20-connection pool emptied before any retry recovered, failing every other request too.

Release the connection before waiting to retry, and cap retries at three 5-second attempts. Under 200 concurrent
batches, 502 responses drop from 14% to none; a request that fails for good now reports after 15 seconds instead of 30.

Fixes: 3f2a9c81b7de ("api: retry failed batch requests")
```

Several changes (shape and tier order only; the headers are this example's, name yours after your change):

```text
orders: import and export orders, reject past delivery dates

Orders could only be entered one form at a time, so moving a customer's backlog in took days of retyping, and a
delivery date already in the past was accepted and then silently skipped by the dispatch schedule.

Add a CSV import to the order list and its line items, validated by the form rules, and a matching export so orders
can be fixed in a spreadsheet and imported back.

Breaking changes:
- Rename orders.ref_old to legacy_ref; run mix ecto.migrate before starting the new release.
- Add an imports queue to the Oban config: imports run as jobs and stay pending without it.

Order import:
- Import orders from a CSV on the list page, reporting each rejected row with its validation message.
  - Match customers and products by code, so a file needs no database IDs.
- Add create-only imports for line items, resolving the order by its number.

Order export:
- Export the import's columns, so an exported file imports back unchanged.

Order forms:
- Reject a delivery date before the order date, which the form accepted.

Shared helpers:
- Move the customer and product lookups shared by forms and import into Shop.Orders.Lookup.

Tests and tooling:
- Cover every import column with a passing and a failing row.

Closes: #12
Co-Authored-By: Jane Doe <jane@example.com>
```

## Output

Reply in English by default; when the user asks for or writes in another language, reply in that one. The commit message itself stays in
English. When drafting, return ONLY the raw commit message: no commentary, no wrapping markdown tags. When committing, report each
commit's hash and subject (and, in atomic mode, the tree check). The one exception: when the diff holds a problem the message must not hide (a
secret or personal data, unrelated changes staged together, a claim the diff does not support) or these rules require telling the user
something, say so in one line before the message.
