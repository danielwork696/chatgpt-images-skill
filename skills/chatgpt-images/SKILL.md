---
name: chatgpt-images
description: >-
  Use this INSTEAD OF imagegen for every image request (generează/fă o imagine, poză, banner, reclamă; сделай
  картинку, баннер, креатив; make/edit an image). Generates and edits images with ChatGPT Images on the ChatGPT
  subscription, no API key: tested briefs, correct Romanian/Russian/English text, exact output sizes, quality
  check. For website heroes and banners, product photos (white background, lifestyle, transparent cutouts),
  Facebook/Instagram/TikTok ads, posters, infographics, logo concepts, illustrations, icons, YouTube thumbnails,
  and edits (translate the text on a banner, change a background, seasonal variants). Works in Codex (built-in
  image_gen tool) and in Claude Code on Windows (through the installed Codex app).
---

# ChatGPT Images

Turns a request into a good brief, generates it with ChatGPT's image model, checks the result and saves it in
the right size. Uses the ChatGPT login; images spend the plan's Codex usage limits (3–5× faster than text
turns), so make what is needed, not dozens of variants.

## Step 0 — pick the path

| You are | Generate with | Then |
|---|---|---|
| **Codex** (you have the built-in `image_gen` tool) | `image_gen` directly | `scripts/save-image.ps1` to resize/convert/copy |
| **Claude Code or another agent** on Windows | `scripts/gen-image.ps1` | nothing: it saves the file itself |

In Codex, **never** run `gen-image.ps1` for a normal job: it would start a second Codex inside this one.
Paths below are relative to the folder this SKILL.md is in; use its absolute path when running scripts.

## Workflow

1. **Understand the job.** Where is the image used (page section, platform, final pixel size)? Exact text and
   language(s)? Brand colors, fonts, logo? Real product photos to keep identical? Look at the project (existing
   images, CSS colors, layout) before asking. Ask only when a blocking detail is missing, such as the exact ad
   copy; otherwise choose sensibly and say what you chose.
2. **Pick shape and size** from the table below.
3. **Write the brief** with the schema below. Start from `references/recipes.md` for common jobs, and follow
   `references/prompting-guide.md` for text, photorealism, products, edits and consistency.
4. **Generate** on the path from Step 0. One call per distinct image.
5. **Look at every result** and go through "Quality check". Do not hand over an image you have not looked at.
6. **Fix one thing at a time**: a sharper brief, or an edit of the result ("change only X; keep everything
   else unchanged"). Up to ~3 rounds, then show the best result and say what still differs.
7. **Deliver**: descriptive kebab-case name in the project (e.g. `img/hero-winter-sale.jpg`), never overwrite an
   existing file unless asked, update HTML/CSS references if that was the task. Report path, size and brief.

## Path A — Codex (built-in `image_gen`)

1. Put the shape as the first line of the brief: `Canvas: 16:9 aspect ratio (landscape, wider than tall).`
   The tool has no size parameter; the shape comes from the prompt.
2. Transparent background: set the tool's transparent-background option and also say it in the brief.
3. Local photos (product, logo, image to edit): open each with `view_image` first, so it is in the
   conversation, then pass it as a reference. Name its role in the brief: `Image 1: product to keep identical.`
   Max 5 images.
4. Send the brief verbatim; keep quoted text exact, including ă â î ș ț and Cyrillic.
5. The original is saved under `$CODEX_HOME/generated_images/` (default `~/.codex/generated_images/`). Copy it
   into the project at the final size:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill folder>\scripts\save-image.ps1" -In "<generated.png>" -Out "<project>\img\hero.jpg" -Size 1920x1080
```

`-Size` (optional) cover-crops and resizes. `.jpg` is flattened on white, `.png` keeps transparency. An existing
file is kept and `-v2` is written, unless `-Force`. Output is one JSON line with `path`, `width`, `height`, `has_alpha`.
Not on Windows: copy the file, and resize with whatever is available (`sips`, ImageMagick, Pillow).

If the plan's limit is reached, say so and give the reset time if the message has one. Do not switch to a paid
service or an API key unless the user asks for it.

## Path B — Claude Code (through the installed Codex app)

Needs the ChatGPT/Codex desktop app or Codex CLI on the same computer, signed in with ChatGPT. The script runs
`codex exec` in the background and copies the result to `-Out`. ~20–80 s per image; at most ~3 runs in parallel.
Write the brief to a UTF-8 file first.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill folder>\scripts\gen-image.ps1" -PromptFile "<brief.txt>" -Out "<project>\img\hero.jpg" -Aspect 16:9 -Size 1920x1080
```

| Parameter | Meaning |
|---|---|
| `-PromptFile` / `-Prompt` | The brief (a file is safest for diacritics/Cyrillic). |
| `-Out` | Destination `.png` or `.jpg`. With `-Count` > 1 → `name-1`, `name-2`… |
| `-Aspect` | `1:1`, `16:9`, `9:16`, `4:5`, `5:4`, `3:2`, `2:3`, `4:3`, `3:4`, `21:9`, `3:1`. The `Canvas:` line is added for you. |
| `-Size WxH` | Exact final pixels (cover-crop + resize). Without `-Aspect` the nearest shape is chosen. |
| `-Ref "a.jpg,b.png"` | Input images (max 5), Image 1, Image 2… in order. |
| `-RefRole "role 1\|role 2"` | Role per image, separated by `\|`, e.g. `product to keep identical`, `style reference`. |
| `-Edit` | The first `-Ref` is the image to modify; everything not mentioned stays. |
| `-Transparent` | Real alpha background (forces `.png`). |
| `-Count N` | N variants (1–6) of the same brief. |
| `-Force` | Overwrite `-Out` (default: write `-v2`, `-v3`…). |
| `-SavePrompt` | Also write `<name>.prompt.txt`. |
| `-Provider` | `auto` (default), `chatgpt` (never uses kie.ai), `kie` (only kie.ai, paid). |
| `-TimeoutSec`, `-KeepWork`, `-FullConfig` | Time limit (900), keep temp files, load the full Codex config. |

Output is one JSON line: `{"ok":true,"files":[{"path","width","height","has_alpha",…}],"provider":…}` or
`{"ok":false,"error",…}` with exit code 1.

## Optional: kie.ai backup (paid, off by default)

Only for users who set their own `KIE_API_KEY` by running `scripts/set-kie-key.ps1`. Without a key nothing is
sent or charged. With a key, `gen-image.ps1` in `auto` mode uses kie.ai (GPT Image 2.6, about $0.03 per 1K image)
when ChatGPT is at its limit or unavailable; never after a content refusal. Tell the user when an image came from
kie.ai and what it cost (`kie.credits_used`, `kie.usd_approx`). Reference images are uploaded to kie.ai's temporary
storage. In Codex, use it only when the user asks: `gen-image.ps1 -Provider kie …` (needs network approval).
Never ask for the key in chat; never print it.

## Shape and size table

Native output is about 1.6 MP: 1:1 → 1254×1254 · 16:9 → 1672×941 · 9:16 → 941×1672 · 3:1 → 2172×724.

| Use | Shape | Final size | Format |
|---|---|---|---|
| Website hero, full width | 16:9 | 1920x1080 | jpg |
| Slim site banner / slider strip | 3:1 | 1920x640 | jpg |
| Section image / blog inline | 3:2 or 4:3 | 1200x800 / 1200x900 | jpg |
| Product photo (shop, marketplace) | 1:1 | 1200x1200 | jpg (white bg) / png (cutout) |
| Category tile | 4:5 or 1:1 | 800x1000 / 800x800 | jpg |
| Instagram/Facebook feed | 4:5 | 1080x1350 | jpg |
| Square post / carousel | 1:1 | 1080x1080 | jpg |
| Story / Reels / TikTok | 9:16 | 1080x1920 | jpg |
| Facebook link ad / OG share image | 16:9 | 1200x628 / 1200x630 | jpg |
| YouTube thumbnail | 16:9 | 1280x720 | jpg |
| Pinterest pin | 2:3 | 1000x1500 | jpg |
| Icon / logo concept | 1:1 | 512x512 … | png, transparent |

Upscaling beyond ~1.2× of the native size softens the image; print and 4K need an upscaler or the paid API.

## Brief schema

Order: canvas/use → scene → subject → details → style → composition → light → color → text → constraints.
Use only the lines that help; add a line when it materially helps.

```text
Use case: <photorealistic-natural | product-mockup | ads-marketing | ui-mockup | infographic-diagram |
          logo-brand | illustration-story | stylized-concept | productivity-visual | historical-scene |
          edit: text-localization | precise-object-edit | lighting-weather | style-transfer | compositing |
          identity-preserve | background-extraction>
Asset type: <where it is used, e.g. "homepage hero, headline added later in HTML on the left">
Primary request: <one sentence: what the image is>
Input images: <Image 1: role; Image 2: role>        (only with reference images)
Scene/backdrop: <place, time, season, environment>
Subject: <main subject, appearance, action, pose>
Style/medium: <photorealistic photo / 3D render / flat vector / watercolor …>
Composition/framing: <shot size, angle, where the subject sits, negative space for text/UI>
Lighting/mood: <light source, time of day, mood>
Color palette: <brand colors with hex>
Materials/textures: <real surface detail>
Text (verbatim): <each text block: "exact text" — size, weight, font style, color, position>
Constraints: <must keep / must avoid: no other text, no logos, no watermark …>
```

## Prompt rules (details in references/prompting-guide.md)

- **Text:** every string in straight double quotes, `verbatim, exactly once`, each block with its role, size,
  weight, color and position, ending with `no other text`. Headline ≤ ~6 words, ≤ 3–4 blocks, ≤ ~25 words per
  image. For Romanian add "correct Romanian diacritics, ș and ț with comma below". Name the font style (clean
  sans-serif / regular serif): script and italic fonts blur the marks. Spell unusual names letter by letter.
  Prices exactly as they must appear (`"4 999 lei"`, `"−30%"`).
- Long copy, changing prices, SEO text or text to edit later → generate without text, leave empty space, and
  put the text in HTML/CSS.
- **Photorealism:** say `photorealistic`, add camera language, real light and real texture.
- **Real products/logos:** pass the real photo/logo and say `keep identical: shape, proportions, colors, label,
  logo`. Never let the model invent the client's product or redraw a logo from words.
- **Edits:** `change only X; keep everything else unchanged`; repeat the invariants every round.
- **Series:** the same style block word for word in every brief; pass the first good image as reference.
- **Language versions:** approve one master, then make the others as text-only edits of it.
- Don't add people, props, slogans or brands the user did not imply. Always `no watermark`; `no logos` unless
  a logo is supplied.

## Quality check

1. Every text string letter by letter: diacritics/Cyrillic, numbers, nothing duplicated or extra.
2. Subject, item count, product identical to the reference, brand colors.
3. Composition fits the use: empty space where HTML text goes, story safe zones, nothing important at the edges.
4. Artifacts: hands, faces, eyes, warped lines, melted details, odd reflections.
5. File: right size and format, `has_alpha: true` when transparency was requested.

## When it does not work

- **Refusal** (public figures, other companies' logos, adult/violent content, fake documents): rephrase with a
  generic person or unbranded product, or tell the user. Do not try to get around it.
- **No `image_gen` tool in Codex:** the user should sign in with ChatGPT (not an API key), update Codex, and
  open a new chat.
- **`codex.exe not found` (Path B):** install or open the ChatGPT/Codex app, or set `CODEX_EXE`.
- **Usage limit:** wait for the reset, or use the optional kie.ai backup.
- **Weak spots:** dense layouts, recurring characters drifting, interlocking hands, liquids, ratios beyond 3:1.
- Vector logos, icon systems, charts from real data → build them as SVG/HTML instead.
