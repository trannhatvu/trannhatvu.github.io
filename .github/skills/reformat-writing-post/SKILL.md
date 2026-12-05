---
name: reformat-writing-post
description: 'Reformat a normal Markdown document as a publishable post for this Astro GitHub Pages site. Use when a Markdown file needs the writing collection frontmatter, structure, code formatting, and validation required by src/content/writing.'
argument-hint: '[path to a Markdown file]'
user-invocable: true
---

# Reformat a Writing Post

Turn the supplied Markdown document into a polished post in
`src/content/writing/`. Preserve the author's technical meaning and useful
examples. Reformat the document; do not silently change commands, conclusions,
or recommendations.

## 1. Inspect the repository and source

1. Read the complete source document before editing it.
2. Read `src/content/writing-schema.mjs` and the publishing instructions in
   `README.md`; they are the source of truth for metadata.
3. Compare two or three nearby published posts in `src/content/writing/`,
   especially posts of the same `kind` and language. The Windscribe Proxmox
   guide is a useful model for a detailed technical checklist.
4. Inspect the repository status. Preserve unrelated edits. If the source is
   outside the repository or a destination filename is ambiguous, do not
   discard the original.
5. If the document already has frontmatter, preserve valid factual metadata.
   Fill only missing or invalid fields.

## 2. Prepare the destination

Store `.md` or `.mdx` content in `src/content/writing/` with a lowercase,
URL-safe filename made from the title:

- Use lowercase letters, numbers, and hyphens.
- Avoid spaces, underscores, accented characters, and dates unless needed for
  disambiguation.
- Keep the existing filename when it already follows the convention.
- Add a language suffix such as `-vi` only when another language needs the
  same slug.
- Do not overwrite a different post silently.

The filename is the published slug. A file named `example.md` becomes
`/writing/example/`, unless its `kind` is `note`, in which case it becomes
`/notes/example/`.

## 3. Add valid frontmatter

Place one YAML frontmatter block at the top of the file:

```yaml
---
title: "Descriptive article title"
description: "A concise, useful summary of the reader outcome."
date: 2026-01-01
lang: en
kind: tutorial
tags: ["Proxmox", "Networking"]
draft: false
starter: false
---
```

Follow these rules:

- `title` must identify the subject clearly and match the source heading.
- `description` must summarize the concrete outcome, not repeat the title or
  begin with "In this article".
- `date` must use `YYYY-MM-DD`. Reuse an explicit source date; otherwise use
  the current date for newly published content. Never invent a historical
  date.
- `lang` is `en` or `vi`, based on the language of the body.
- `kind` is `tutorial` for a step-by-step procedure, `article` for an essay
  or explanatory post, and `note` for a short focused observation.
- `tags` must contain at least one item. Reuse existing tag spelling and
  capitalization where possible; introduce only topic terms useful for
  browsing.
- Use `draft: false` only when the caller is preparing the post for publication.
  If the source is incomplete or unverified, keep `draft: true`.
- Use `starter: false` for user content. Preserve `starter: true` only for a
  site starter fixture.
- Quote titles and descriptions that contain YAML-sensitive punctuation.

Remove a duplicate body-level `#` title after moving it into frontmatter. The
layout renders `title` as the article heading.

## 4. Shape the article

Open with a compact introduction before the first section. State what the
reader will build, learn, or verify, and mention important prerequisites.

Use the strongest structure supported by the source:

- `##` for major sections and `###` for subsections.
- Numbered major headings when readers must follow the steps in order, as in
  a complete installation checklist. Otherwise prefer descriptive unnumbered
  headings.
- Short paragraphs with one idea at a time.
- Lists for prerequisites, actions, caveats, and ordered procedures.
- Tables only for compact reference values, options, or error-to-solution
  mappings.
- Task-list syntax (`- [ ]`) for steps the reader is expected to verify.
- Explicit "Expected" results after commands whose output matters.
- A final verification section or conclusion for long procedures.
- Horizontal rules sparingly; do not add one after every section.

Keep the technical substance. Do not invent a requirement, version, result,
or explanation to make the article appear more complete. Convert repeated or
vague text into clear prose only when the meaning is already present.

## 5. Normalize Markdown and code

- Put a language identifier on every fenced code block. Use accurate names
  such as `bash`, `text`, `ini`, `yaml`, `json`, `cpp`, `nft`, or `mermaid`.
- Use `bash` for commands and `text` for command output or filesystem layouts.
- Keep each command block self-contained enough to understand its context.
- Put filenames, commands, interfaces, services, and literal values in inline
  code instead of bold text.
- Use bold only for short emphasis or labels such as `**Expected:**` and
  `**Why?**`.
- Prefer inline Markdown links over raw HTML unless the source needs HTML for
  layout that Markdown cannot express.
- Retain useful diagrams, links, and image references. Do not create broken
  local paths.
- Keep ordered checklists and step dependencies in their original logical
  order.
- Use ASCII shell examples unless the article itself requires Unicode.

Do not alter working configuration syntax while restyling it. Preserve
whitespace where it is significant.

## 6. Protect sensitive and hazardous content

Before saving:

1. Replace private keys, passwords, tokens, API secrets, and provider account
   details with obvious placeholders such as `YOUR_PRIVATE_KEY`.
2. Never print or preserve a newly discovered secret in frontmatter, prose,
   command output, or examples.
3. Keep warnings close to commands that can remove data, replace firewall
   rules, expose a service, or interrupt network access.
4. Prefer recoverable, scoped commands. For example, avoid a blanket
   `flush ruleset` when the intended operation affects one table.
5. Do not claim that an unsafe or environment-specific command is universal.
   Name the tested assumptions and show how to adapt them.

## 7. Verify the result

After editing, check:

1. The file has exactly one complete frontmatter block and all schema fields.
2. The body does not repeat the frontmatter title as an H1.
3. Every heading level is sequential and every code fence is closed and
   labeled.
4. Commands, filenames, links, placeholders, and expected outputs remain
   consistent.
5. No private key, token, password, or personal account identifier remains.
6. The slug and section agree with `kind`.
7. `draft: false` is used only for content that is ready to publish.

Run the smallest useful validation, escalating when formatting alone cannot
prove the post renders:

```bash
npm run check
npm run build
```

If repository tests cover content routes or search, also run:

```bash
npm test
```

Report the created or updated path, the final slug and route, the metadata
inferred from the source, and the validation results. Surface failed checks
explicitly; do not describe an unrendered post as published.
