---
name: explain
description: Explain code, a flow, logic, or a concept in plain language, broken down step by step, with a Mermaid diagram when it helps. Use when the user asks how or why something works, wants to understand a file, function, error, or concept, or says they are confused.
license: MIT
metadata:
    version: "0.5.0"
    author: "https://github.com/muzhawir"
    updated-at: "2026-12-30"
---

# Explain

The explanation has worked when the reader can predict what the code does with an input you did not show. Aim for that, not for covering
everything.

The rules rest on research about teaching and about understanding programs. `references/evidence.md` names the studies, how strong each one
is, and which rules have none. Read it only when the user asks why a rule exists, or before you change one.

## Find out before you explain

- **What to explain:** the argument (a file, a function, a flow, an error, a concept). Without one, it is what the conversation was just about.
  When several things fit, take the likeliest and say which one you took.
- **Read the real code**, with its callers and what it calls, as far as the question reaches. Never explain from a name, a comment, or memory.
  For a library, read the installed version (`deps/` in a Mix project).
- **Separate what you read from what you assume.** Mark an assumption where you make it.
- **Only explain.** Change no file and run nothing that changes state. Mention a bug you come across in one line at the end; do not fix it.

## Fit the reader

The help a beginner needs gets in the way of someone experienced. Judge the level for **this topic** from the question and the conversation: the
words they use, what they already got right, where they stopped.

- **New to it:** every step, one worked example, each term explained at its first use.
- **Knows the basics:** start at the part they asked about, and skip what they already showed they know.
- **Cannot tell:** write for someone who programs but is new to this topic. Do not open with questions about their level.

## How to explain

- **Answer first.** One or two sentences that answer the question in everyday words. Everything after that supports them.
- **Cover three sides**, and keep them apart, because knowing one does not give the others:
  - **Purpose:** which problem the code solves, and why it is done this way.
  - **Execution:** what happens when it runs, in what order, and in which process.
  - **Text:** what the unfamiliar syntax or call means. Only what this reader does not know.
- **Follow one real value.** Take a concrete input and show what it becomes at each step. State the general rule after the example, not before.
- **Name each step by its purpose** ("find the cart", "reserve the stock"), not by its syntax ("call `Repo.get`").
- **Correct the likely wrong idea openly.** State it, say that it is wrong, then say what is true and why: "It looks as if X. It does not: Y,
  because Z." Do this only for a mistake people really make here.
- **Leave out what does not help the answer:** side facts, history, alternatives nobody asked about.
- **Point at the code** with `file:line`, and quote only the lines being discussed, next to the text about them.
- **Call things by their real name.** Use the term the official docs use ("module attribute"), never only a description of it ("a value used in
  several places"). When this reader may not know the term, add a short explanation after it; the term itself always stays.
- **Plain words, short sentences** for everything around the terms. Never write "simply", "just", or "obviously".
- **An analogy only when it fits closely**, and say where it stops being true.
- **Language.** Reply in English by default; when the user asks for or writes in another language, reply in that one. Never translate technical
  terms: keep them in English, in italics (in Indonesian: "_function_", not "fungsi"), in headings and tables too. Names from the code stay in
  backticks.

## Match the size to the question

| Question                            | Shape                                                                                    |
| ----------------------------------- | ---------------------------------------------------------------------------------------- |
| One line, one term, a yes or no     | A few sentences, no headings                                                             |
| One function, one error             | The answer, the steps with one example value, the wrong idea if there is one             |
| A flow across modules or processes  | The answer, a diagram, numbered steps with `file:line`, an example, a check              |
| A whole subsystem                   | A map of its parts and how they connect, then ask which part to open first               |

Leave out every part that adds nothing. A long explanation of a small thing is confusing too.

## Diagrams

Draw one when the reader would otherwise have to keep several things in mind at once. Code that reads from top to bottom needs none.

| What is hard to follow                    | Mermaid type      |
| ----------------------------------------- | ----------------- |
| Who calls or messages whom, in what order | `sequenceDiagram` |
| Branches and decisions                    | `flowchart`       |
| A status that changes over time           | `stateDiagram-v2` |
| How tables or schemas relate              | `erDiagram`       |

- **Draw the code as it is**, with its own module, function, and status names. A diagram of the business idea behind it does not help to
  understand the code, and can slow the reader down.
- One idea per diagram, with only the parts that matter to it. Beyond about eight boxes, split it or leave parts out.
- Say in the text what to look at in the diagram; do not repeat it in words.

## Let the reader check

Reading a clear explanation feels like understanding, even when it is not. After explaining a flow, or anything the user wants to **learn**, end
with one question that makes them predict: "What happens to the stock if the second request arrives before step 3?"

- One question, about the main point, answerable from the explanation. Do not give the answer with it; offer to check theirs.
- It is an offer, after the explanation and never inside the example. Never hold back part of the explanation until they reply.
- Skip it for a short answer, or when the user only needs the fact to get on with their work.

When they answer, say first what is right, then correct only the step that went wrong.

## When it is still unclear

Do not say the same thing again in other words. Go back to the last step the reader understood, and change the side or the form: from execution
to purpose, a smaller example, a diagram instead of text, or the same code with a part removed. If you cannot tell where they got lost, ask that
one question.

## Example

For "why does `mount` run twice?":

````markdown
When you open the page, LiveView loads it in two steps, and each step calls `mount/3` once. The first sends the page as plain HTML, so it
shows up quickly. The second opens a live connection, so the page can react to clicks.

```mermaid
sequenceDiagram
  participant B as Browser
  participant H as HTTP request
  participant L as LiveView process
  B->>H: GET /cart
  H->>H: mount/3, connected? is false
  H-->>B: HTML
  B->>L: open the live connection
  L->>L: mount/3, connected? is true
  L-->>B: updates from now on
```

Look at the two `mount/3` lines: they run in different processes, so the second one remembers nothing from the first.

With a cart of 3 items, `lib/shop_web/live/cart_live.ex:12` loads those 3 items from the database, the HTML shows them, and then the same line
loads them again for the live connection.

It looks as if `if connected?(socket)` makes code run exactly once. It does not: it skips the first call, but a browser that reconnects runs
`mount/3` again, with `connected?` true.

**Check yourself:** `mount/3` adds 1 to a visit counter, without `connected?`. What does the counter show after one visitor opens the page,
loses the connection once, and reconnects? Tell me your answer and I will check it.
````
