# Collaboration and Publishing

This Obsidian vault is published with GitHub Pages at https://cogniti-research.github.io/collaborations-and-publishing/. Every push to `main` rebuilds the site within a minute or two; the Actions tab shows each "pages build and deployment" run.

## How the site is put together

- `index.md` is the home page: a table of contents for the document. Each section is a `##` heading, a one-line description, then one card per topic.
- `content/Cogniti SoTL Collaboration Opportunities 2027.md` is the document, published at `/opportunities/` (set by `permalink` in its front matter). Its sidebar contents list is built automatically from the `##` sections and `###` topics.
- `_layouts/` and `assets/` hold the page templates, styles and script. `_config.yml` holds the site title, description and header links.

## Writing the document

- `#` is the page title, used once at the top.
- `##` starts a section (for example Research pitches or Potential groups) and `###` a topic within it. These appear in the sidebar contents and on the home page.
- `####` is for a heading inside a topic, such as a journal name. These don't appear in either contents list.
- Separate items on one line with a middle dot (·), not a pipe (|): a line containing pipes can be read as a table.

## Adding a topic

Add it to the document under the right `##` section as a `###` heading.

On a computer with the index hook set up (below), the next commit adds a card for it to `index.md`. The card's title is the heading, and the first line under the heading becomes its subtitle when it is short (a presenter's name, for example), so check the new card and tidy its wording in `index.md` if needed. Your edits are kept: the hook only adds cards for new topics, removes cards for deleted ones and keeps the order in step with the document. Section names and descriptions in `index.md` are kept as you write them too, and a new section starts with its heading from the document and no description. A section with no `###` topics gets a single card linking to the section itself.

Each card links to `opportunities/#` plus the heading in lower case with punctuation removed and spaces as hyphens, e.g. `opportunities/#research-pitches`. If two headings are the same, the second one gets `-2` on the end. Renaming a heading changes its link; the hook replaces the old card with a new one, so re-tidy its wording afterwards.

## Setting up the index hook

Do this once on each computer that edits the vault. It needs nothing installed beyond Git, which Obsidian Git already uses, and the PowerShell that comes with Windows.

1. Open PowerShell in the vault folder. On Windows 11, right-click the folder in File Explorer and choose "Open in Terminal"; otherwise open PowerShell from the Start menu and run `cd "<path to the vault>"`.
2. Run `git config core.hooksPath scripts/hooks`.

From then on, every commit (including Obsidian Git's automatic backups) runs `scripts/Update-Index.ps1` first. If the script fails, the commit still goes ahead without updating `index.md`. To rebuild the index by hand, run `powershell -ExecutionPolicy Bypass -File scripts/Update-Index.ps1`.

## Links and Obsidian

GitHub Pages doesn't understand Obsidian `[[wikilinks]]`, so use standard Markdown links in published notes. In Obsidian, go to Settings > Files and links, turn off "Use [[Wikilinks]]" and set "New link format" to "Relative path to file".

Links between notes are converted to page links automatically, as long as the file path has no spaces. For a note whose path has spaces, add a `permalink` to its front matter and link to that URL instead, as the home page does with `opportunities/`.
