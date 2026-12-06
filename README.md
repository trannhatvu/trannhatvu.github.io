# Raini’s Petit Coin

A static personal blog with an English interface and English/Vietnamese writing
about code, technology, everyday discoveries, and life abroad. It uses Astro,
TypeScript, Tailwind CSS, Markdown/MDX, Pagefind, and Mermaid. No database, paid
API, cookies, or analytics. The layout is an original lightweight theme rather
than a fork of AstroPaper.

## Run locally

Use Node **22.23.4 or newer** for direct npm commands (`nvm use` if you use nvm).
Install [Just](https://just.systems/) to use the shortcuts below.
Just runs its recipes with the pinned Node 22.23.4 runtime, even if your system
Node is older. The first run may download Node and npm through `npm exec`.

```sh
just install
just dev
```
Common helpers after `just install`:

```sh
just                 # list available recipes
just pages-config     # regenerate Pages CMS config
just dev              # run Astro's hot-reloading development server
just verify           # type-check, build, and run static and browser tests
just publish          # build and publish dist/ to the gh-pages branch
```

`just install` installs npm dependencies and Chromium. Use `just dev` while
editing; it reads the source tree and reloads changes automatically. Search is
generated during the production build, so development mode displays an
explanatory message instead of a broken index.

To inspect the production output without publishing it, run:

```sh
npm run build
npm run preview
```

## Personalize before publishing

- Edit your display name and `portrait` path in [src/lib/site.ts](src/lib/site.ts).
  Put your own photo in `public/images/` and use `/images/your-photo.webp`.
  Initials are deliberately used until a real portrait is provided.
- Update the About page text in [src/lib/site.ts](src/lib/site.ts).
- Review or replace the starter articles. They are labeled visibly through
  `starter: true`; set that to `false` after adapting them.
- If your GitHub username differs, update `site` in
  [astro.config.mjs](astro.config.mjs) and `url` in
  [src/lib/site.ts](src/lib/site.ts).

System fonts avoid external font requests. The theme follows your OS initially;
an explicit choice is stored locally in your browser.

## Publish a post

Create a Markdown file in `src/content/writing/`.
GitHub's **Add file → Create new file** editor is sufficient. Commit the source
to `main`, then run `just publish` from a local checkout to deploy it.

Astro treats Markdown as a source format. It is rendered into
`dist/writing/<slug>/index.html`; the source `.md` file is intentionally not
copied into `dist/`.

### Edit with Pages CMS

The repository includes a Pages CMS configuration in [`.pages.yml`](.pages.yml).
After pushing it to GitHub, open [Pages CMS](https://app.pagescms.org), select
this repository, and choose **Writing** from the content navigation. The editor
exposes the post metadata and a rich-text Markdown body; saved changes go back
to GitHub. Pull those changes locally before publishing with `just publish`.

The checked-in configuration is generated from the Astro writing schema. After
changing that schema or its Pages CMS editor metadata, run `just pages-config`
and commit the updated `.pages.yml`. `just verify` checks that the generated
file is current as part of the Astro validation.

```yaml
---
title: "Your article title"
description: "A short, useful summary."
date: 2026-11-11
lang: en
kind: tutorial
tags: ["GitLab CI", "Automation"]
draft: false
starter: false
---
```

- Use `kind: note` for the separate Notes feed.
- Use `kind: article` for essays and general writing; both articles and tutorials
  appear in Writing.
- Set `lang` to `en` or `vi`; it controls the article document language and date
  formatting. Search covers both languages in one shared index.
- Filenames become URLs: `example.md` becomes `/writing/example/`
  (or `/notes/example/` for a note).
- Use URL-safe, lowercase filenames. Keep tags consistently named.
- Both languages share the same root-level pages, topics, and search page.
  The interface and navigation remain in English; article URLs have no
  language prefix.
- Filenames must be unique across both languages. Add a language suffix when
  the same filename is already in use.
- Dates control ordering, **not scheduled publishing**. Set `draft: true` to
  exclude unfinished content. Drafts are not rendered even in local development.
- Future interactive components can be imported from `.mdx` articles.

### Comments

Article discussions are powered by [Giscus](https://giscus.app/) and hosted in
the repository's **Announcements** category on GitHub Discussions. Readers can
view comments without signing in; commenting and reactions require a GitHub
account. Giscus creates a discussion for an article when needed, so there is no
need to publish a separate welcome discussion.

### Code, diagrams, and images

Fenced code blocks with a language get Shiki syntax highlighting, line numbers,
and copy buttons. For example, use `cpp` after the opening fence for C++.
Use a `mermaid` fence for diagrams; Mermaid loads only when a diagram is present.
Invalid diagrams show an explicit error and preserve their source.

Keep screenshots in `public/images/`, reference them as `/images/filename.webp`,
and provide meaningful alt text. For a caption, use:

```html
<figure>
  <img src="/images/pipeline.webp" alt="The check stage passing in GitLab" loading="lazy" />
  <figcaption>The smallest useful pipeline: one check stage.</figcaption>
</figure>
```

The 8 remaining migrated WordPress posts are in the same writing collection.
Their 6 retained authorized images and the author avatar live directly in
`public/images/` with descriptive filenames; images from other sources remain
links.

## Deploy to GitHub Pages

1. From a local checkout with push access to `origin`, run `just publish`. This
   builds the site and search index, then creates or updates the `gh-pages`
   branch with the rendered contents of `dist/`.
2. In **Settings → Pages → Build and deployment**, choose **Deploy from a
   branch**, then select `gh-pages` and `/(root)`.
3. After updating content through Pages CMS, pull the changes locally and run
   `just publish` again. Publishing is manual and does not require a GitHub
   Actions runner.
4. Visit `https://trannhatvu.github.io/`. Both languages share the root-level
   site; no language prefix or custom domain is needed.

This configuration is for a user-site repository at the domain root, not a
project site hosted under a repository subpath. No GitHub repository is created
or published by the local setup itself. `just publish` pushes only the generated
`gh-pages` branch with its history preserved; it does not force-push `main` or
`gh-pages`. The custom domain is stored in `public/CNAME`, so each build copies
it into `dist/CNAME` and every publish retains the domain.

## Validation

`npm test` checks the **built** site: root routes, local links and anchors,
canonical URLs, both content languages without language-prefixed routes, draft
exclusion, syntax highlighting, search output, and the GitHub Pages branch
artifact. Build before running it.

Run `just verify` locally to type-check the project, build the site, and check
static output and reader interactions. Install the required dependencies and
Chromium first with `just install`.

The equivalent direct browser-test commands are:

```sh
npx playwright install chromium
npm run build
npm run test:browser
```
The browser runner starts a temporary production preview automatically, or
reuses an existing preview at port 4321 during local development.
