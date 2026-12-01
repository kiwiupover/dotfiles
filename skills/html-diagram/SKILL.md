---
name: html-diagram
description: Use when the user asks for an HTML diagram, an architecture overview, or flow diagram, or a visual explainer page.
---

# HTML diagram

The design system lives in `~/code/design-system/`. Its spec is `DESIGN.md`, and `examples/starter.html` is a working page built from it. The spec is the source of truth: take every color, size, radius, shadow and easing from it, never from memory.

## Overrides

These win over `DESIGN.md` and `starter.html`.

- **Desktop only.** Design for a 1440px-wide window. Delete the starter's narrow-screen `@media (max-width: …)` rules, keep the reduced-motion ones, and skip the spec's mobile and breakpoint guidance and checks.
- **Plain hero.** The hero is an h1 and a short lede on plain white, and the first section follows directly. The h1 names what the page covers. The lede explains what is happening in factual sentences, including any status the reader needs (proposed, in testing, live). Leave out the starter's blue glow (`.hero__glow`), pill, buttons, product frame and word-by-word animation, wherever a template asks for them.

## Steps

1. **Pick the views.** Read `~/.agents/skills/show-me/SKILL.md` and use its guidance to choose the smallest set of views (pseudocode, call tree, component tree, file tree, flow, diff) that makes the point. Those views become the page’s sections. Done when you can name each view and the question it answers.
2. **Pick the shape.** Decide what the diagram must show (a runtime flow, layers, before/after, a decision) and match it to a template in DESIGN.md §8 (8.1 architecture overview, 8.2 feature walkthrough, 8.3 before/after, 8.4 decision doc). For a single diagram with no surrounding page, use one framed section: badge, two-tone h2, one diagram panel. Done when you can name the template and every node and edge the diagram will draw.
3. **Read the spec.** Read DESIGN.md §1 (principles), §2.5 (token block), §3 (type), §5 (surfaces), §7.12 (flow nodes and connectors), §8.5 (diagram rules), §10 (do, don’t, checklist), plus the §7 components your template uses. Done when every component on the page traces to a section you read.
4. **Build one file.** Start from `examples/starter.html`: keep its `<head>` (fonts, `:root` tokens, base styles), drop the sections you don’t need, and add yours. Render show-me’s text views (pseudocode, trees, diffs) as code blocks (§7.10) and its flow views as diagrams (§7.12, §8.5), not Mermaid. Single file, inline CSS and SVG, no build step. Draw diagrams as HTML nodes with an SVG wire layer, or as hand-placed inline SVG. Write to the path the user names, otherwise `/tmp/html-diagram/<slug>.html`.
5. **Verify.** Load the agent-browser skill and screenshot the full page in a 1440 × 900 window. Look at the shot and fix what looks off: overlapping wires or nodes, labels that get cut off, horizontal scroll, missing frame rails. Then go through the §10 pre-ship checklist, applying the overrides above. Done when the screenshot looks clean and every applicable checklist item passes.
6. **Hand off.** Run `open <path>`. In chat, give the path plus a sentence or two on what the page shows, following show-me’s rule of keeping prose short.
