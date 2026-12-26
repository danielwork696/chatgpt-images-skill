# Prompting playbook for ChatGPT Images (gpt-image-2) via Codex `image_gen`

Sources: OpenAI's Codex `imagegen` skill (`%USERPROFILE%\.codex\skills\.system\imagegen\references\`),
OpenAI image-generation docs/cookbook, and our own tests (2026-12-09).

Flags such as `-Aspect`, `-Size`, `-Ref`, `-Edit`, `-Transparent`, `-Count` belong to `scripts/gen-image.ps1`
(Claude Code path). In Codex do the same thing with the built-in `image_gen` tool: write the shape and the image
roles in the brief, attach the references, make one call per variant, and give the final `-Size` to
`scripts/save-image.ps1`.

The model follows instructions literally and reads the whole prompt like a creative brief: the clearer
and more concrete the brief, the better the image. It is not a keyword soup model — write sentences or
short labeled lines, not tag lists.

## Contents
1. How the model reads a prompt
2. Text and typography (Romanian, Russian, English)
3. Photorealism
4. Products and e-commerce
5. Ads, banners and social creatives
6. Website images
7. Infographics, slides, diagrams
8. Logos and icons
9. Illustration styles
10. People
11. Edits and reference images
12. Consistency across a series
13. Iteration strategy
14. Known weak spots
15. Troubleshooting table
16. Sources

---

## 1. How the model reads a prompt

- **Say what the image is for first** (`Asset type: homepage hero`, `Instagram story ad`, `marketplace
  packshot`). The intended use sets polish level, layout conventions and realism.
- **Structure beats length.** Order: canvas/use → scene → subject → details → style → composition → light
  → color → text → constraints. Labeled lines (`Scene/backdrop:`, `Subject:` …) keep complex briefs clear.
- **Be concrete, not adjectival.** "warm late-afternoon sun from the left, long soft shadows" beats
  "beautiful lighting". "oak table with visible grain, linen napkin" beats "nice table".
- **Specificity policy:** if the user's request is detailed, normalize it into the schema without adding
  creative requirements. If it is vague, add only craft detail that materially helps (framing, light,
  negative space, realism cues). Never invent extra characters, props, slogans, brand names or story.
- **Constraints are instructions too:** `no other text`, `no logos`, `no watermark`, `keep X unchanged`,
  `nothing important near the edges`. State them positively where possible ("plain white background")
  and list hard exclusions in `Constraints:`.
- **One image = one idea.** Several focal points, many texts and many objects compete; split into several
  images instead.
- **Counting:** small counts work ("three numbered steps", "two cups"); say the number explicitly and, for
  layouts, how they are arranged ("three equal columns, left to right").
- **Canvas shape** comes from the prompt (the built-in tool has no size parameter). The script adds
  `Canvas: 16:9 aspect ratio (landscape…)`; also describe the layout in that shape ("wide panoramic",
  "tall vertical").

## 2. Text and typography (RO / RU / EN)

gpt-image-2 renders text very well, including Romanian diacritics and Cyrillic (tested: "REDUCERI DE IARNĂ
−30%", "Cumpără acum", "Зимние скидки −30%", "Кофе как в кофейне — дома", "4 999 лей" all exact on the
first try). Rules that keep it that way:

1. **Quote every string** in straight double quotes and lock it: `Include ONLY this text (verbatim)`.
   Never paraphrase the copy inside the brief.
2. **One line per text block** with: role, exact text, size (huge / large / medium / small), weight, font
   style (geometric sans-serif, condensed sans, elegant serif, handwritten script), color, position.
   ```
   Text (verbatim, render each exactly once):
     Headline (top-left, very large, bold white geometric sans-serif): "REDUCERI DE IARNĂ −30%"
     Subline (under headline, medium, white): "Зимние скидки −30%"
     Button (white rounded rectangle under subline, dark-brown bold text): "Cumpără acum"
   Constraints: no other text anywhere
   ```
3. **Close the door:** `no other text`, `exactly once`, `no extra characters, no fake words` — otherwise
   the model may add decorative pseudo-text on packaging, signs, screens.
4. **Keep it short.** Headline ≤ ~6 words, ≤ 3–4 blocks, ≤ ~25 words per image. Dense paragraphs, tables,
   legal text, long price lists → HTML/CSS overlay or several images.
5. **Romanian:** write the correct characters in the brief (ș ț with comma below, not ş ţ cedilla; ă â î)
   and add `correct Romanian diacritics`. Capitals keep diacritics: "IARNĂ", "PAȘI".
6. **Russian/Cyrillic:** write it in Cyrillic directly; do not transliterate; add `Cyrillic letters only,
   no Latin look-alike letters`. Mixed RO + RU in one image works — label each block's language if the
   layout is bilingual. For separate language versions, approve one master and make the others as
   text-only edits of it (keeps the design identical).
7. **Hard words / brand names:** add a spelling hint: `"Chișinău" (C-H-I-Ș-I-N-Ă-U)`.
   **Name the font style whenever text has diacritics.** If you leave it open, the model may pick an
   italic/script font where marks get ambiguous (seen in a test: "salcâm" in a calligraphic italic, the
   circumflex drawn as a wavy stroke close to "ã"). Use clean sans-serif or regular serif for diacritic-
   heavy words, and name the mark: `â = a with circumflex (^), not tilde`.
8. **Numbers, prices, dates:** exactly as they should appear, with the separator you want:
   `"4 999 lei"`, `"−30%"` (real minus sign or hyphen, choose one), `"12.12.2026"`.
9. **Contrast & legibility:** ask for it ("white text on a darkened, low-detail area", "text on a solid
   badge") — busy backgrounds behind text cause misreads.
10. **Text on objects** (packaging labels, signs, T-shirts): describe the surface and that the text follows
    its perspective; keep it to a brand name + one short line.
11. **Check every character** in the result. If one word is wrong, do an edit: `-Ref result.png -Edit`
    with `replace ONLY the text "<wrong>" with "<right>"; keep everything else unchanged`.

## 3. Photorealism

- Say **`photorealistic`** and name the kind of photo: editorial, lifestyle, candid, commercial product,
  architectural, food photography.
- **Camera language:** shot size (close-up, medium, wide, top-down flat lay), angle (eye level, low angle,
  three-quarter), lens (35mm documentary, 50mm natural, 85mm portrait, 100mm macro), depth of field
  (shallow, background softly blurred), occasionally film/look (subtle film grain, natural color grading).
- **Light** as a physical setup: "soft window light from the left", "golden hour backlight with rim
  light", "overcast diffuse daylight", "softbox key light + white bounce".
- **Real texture** fights the plastic AI look: skin pores, fine wrinkles, fabric weave, wood grain,
  condensation on glass, scuffs, crumbs, slight imperfections. Add `natural, not over-retouched`.
- Avoid stacking hype words (`ultra-realistic 8K masterpiece trending`) — they add nothing.
- Camera specs are appearance cues, not physics: use them for look (compression, blur), not exact optics.
- Wide, night or neon scenes need scale, atmosphere and color named explicitly; mood words alone are weak.
- Overly regular, perfectly symmetric details read as AI — ask for natural variation and slight
  imperfection.

## 4. Products and e-commerce

- **Existing product → always pass its photo with `-Ref`** and `-RefRole "product to keep identical"`.
  Then: `keep the product identical: shape, proportions, colors, materials, label text, logo; do not
  redesign or improve it`. Text-only descriptions produce a look-alike, not the client's product.
- **Packshot / marketplace:** pure white `#FFFFFF` seamless background, product centered, ~80–85% of the
  frame, even padding, soft diffused light, subtle contact shadow, no props, no added text.
- **Lifestyle:** realistic context where it is used, product is the sharp hero, background blurred, light
  matches the scene; optional hands/legs (crop the person: "from the knees down", "hands only").
- **Cutout for site sections:** `-Transparent`, "clean edges, no shadow plate". Check `has_alpha`.
- **Same set of products:** identical background color, angle, light and padding wording in every brief.
- **Packaging concepts / new products:** describe material (matte cardboard, glossy PET, brushed
  aluminium), form, label layout and the exact label text.

## 5. Ads, banners, social creatives

- Write it **like a creative brief**: product/service, audience, goal (click, sale, lead), vibe, scene,
  exact copy, offer.
- One focal point, clear visual hierarchy: visual → headline → offer → CTA.
- Leave platform-safe space: stories/Reels keep top ~14% and bottom ~20% free of text; feed ads keep text
  to ≤ ~20% of the area; slim banners put text in the calmest third.
- Offer elements: badges ("orange circular badge with white bold text: "−30%""), ribbons, price tags.
- **Variants for A/B tests:** `-Count 3` with the same copy; or separate briefs changing one variable
  (background color, model vs. product only, headline placement).
- Don't use competitors' brands or celebrities; generic people only.

## 6. Website images

- Hero: decide where the HTML headline goes and ask for **calm, low-detail negative space** there
  ("left 45% calm and slightly darker"); keep the subject away from the edges (mobile crops the sides).
- Match the site's palette: read the CSS variables/hex codes and put them in `Color palette:`.
- Section illustrations of one page: one shared style block, varied subjects.
- Backgrounds/textures: "subtle", "low contrast", "no focal point", "seamless" when tiling.
- Web formats: photos → `.jpg` (the script writes quality 92; compress further in the build if needed);
  flat graphics with text or alpha → `.png`. Final sizes in SKILL.md table.

## 7. Infographics, slides, diagrams

- Name the artifact and audience ("3-step how-to-order infographic for shop customers").
- Give the structure explicitly: number of steps/columns, direction, arrows, icon per step.
- All labels verbatim, short (≤ 4 words per label, ≤ ~25 words total).
- Style: "clean flat vector infographic, consistent rounded icons, lots of whitespace, high contrast".
- Real data charts must be exact → build them with code (SVG/Chart.js); use image_gen for illustrative
  diagrams only. The model may add stray numbers/percentages: verify every figure and label.
- UI mockups: describe the screen "as if the product already exists" (real labels, real content,
  realistic UI), not in concept-art language.

## 8. Logos and icons

- Logos: concept exploration only (`-Count 3`), then redraw the chosen one as SVG. Ask for "flat vector,
  solid colors, strong silhouette, works in one color and at small sizes, no gradients, no mockup".
  Include the exact brand name with a spelling hint.
- Never recreate or imitate an existing company's logo/trademark.
- Icon sets: one icon per run, the same style block for all, `-Transparent`, "single centered object,
  generous padding". Simple line icons → SVG code is better.

## 9. Illustration styles (pick one and name it precisely)

flat vector illustration · isometric 3D illustration · soft 3D clay render · glossy 3D render ·
watercolor with paper texture · gouache children's-book style · pencil sketch · ink line art ·
retro 1970s print with halftone · Swiss typographic poster · paper-cut layered collage ·
low-poly · pixel art · cinematic concept art. Add palette + level of detail + background.
Do not ask for "the style of <living artist>"; describe the visual traits instead.

## 10. People

- Generic, fictional people only (no real public figures; no real private persons without consent).
- Describe age range, look, clothing, expression, pose, what the hands do ("hands naturally holding the
  cup"), gaze ("looking at the product", "looking into the camera").
- Groups: keep ≤ 3–4 people for clean faces/hands.
- For a recurring brand character/model, create an anchor image and reuse it with `-Ref` (section 12).

## 11. Edits and reference images (`-Ref`, `-Edit`)

- Label every input by role (the script writes `Image 1: <role>` lines): edit target, product to keep
  identical, style reference, logo to place, background scene.
- **Edit = invariants first:** `change only <X>; keep <composition, people, products, text, colors,
  lighting> unchanged`. Repeat them in every round — drift accumulates.
- Good edit jobs: translate text (tested RO→RU, layout kept), replace background, remove an object, change
  season/time of day, recolor a product, add a badge, extend a scene to another aspect ratio
  ("extend the scene to 9:16, keep the original content unchanged in the center").
- **Compositing:** "place the product from Image 1 on the table in Image 2; match perspective, scale,
  light direction, shadows; keep Image 2 framing".
- **Style transfer:** "use Image 1 only as style reference (palette, texture, brushwork); new subject: …".
- Max 5 images per run.
- When an area must stay pixel-identical (a logo, a legal line, a face), do not trust the prompt alone:
  composite the approved edited region back onto the original (crop/paste with code), or overlay the
  real logo file after generation.

## 12. Consistency across a series

- Write a **style block** once (style, palette, light, background, framing) and paste it unchanged into
  every brief of the series; vary only `Subject`/`Scene`.
- Generate a strong **anchor** image first; pass it as `-Ref` ("anchor: same character/product/style, keep
  identical") for the next images.
- Same aspect ratio and the same wording of composition for all items of a grid.

## 13. Iteration strategy

1. Start with a clean full brief.
2. Look at the result; find the single biggest problem.
3. Fix that one thing: tighten one line of the brief, or edit the result (`-Edit`) for local problems
   (one word, one object, a color). Regenerate from scratch only for global problems (composition,
   style, wrong concept).
4. Re-state the important constraints every time.
5. For choosing between directions, use `-Count 2..3` once, then iterate on the best.

## 14. Known weak spots (plan around them)

- Precise placement in layout-heavy compositions; many small text blocks.
- Characters/brand elements drift between separate generations (use anchor `-Ref`).
- Interlocking hands, crowds (distorted background faces), 4+ light sources (implausible shadows),
  liquids and pours, neon light bleed, extreme wide angles.
- Counting past ~10 objects.
- Logos come out raster — vectorize/redraw for production.
- Extreme aspect ratios (beyond 3:1 / 1:3) drift toward square.

## 15. Troubleshooting

| Problem | Fix |
|---|---|
| Misspelled / missing diacritic | Edit: replace ONLY "<wrong>" with "<right>"; add spelling hint; shorten text. |
| Extra or fake text appears | `no other text anywhere`; plain surfaces; fewer text blocks. |
| Text unreadable | Put text on a solid badge or calm darkened area; larger size; high contrast. |
| Product doesn't match client's | Pass real photo with `-Ref`, role "keep identical"; list the features to keep. |
| Too "AI / plastic" | photorealistic + lens + real texture + natural light; "not over-retouched". |
| Wrong shape | Check `-Aspect`; describe layout in that shape; `-Size` for exact pixels. |
| Cluttered | Fewer objects; one focal point; "minimal, lots of negative space". |
| Hands/faces odd | Fewer people, simpler poses, crop (hands only / from behind), or edit that area. |
| Style drifts across a series | Same style block word-for-word + anchor `-Ref`. |
| Transparent came back opaque | Retry with `-Transparent`; else flat #00FF00 background + `remove_chroma_key.py`. |
| `ERROR:` refusal | Remove real names/brands/sensitive content; describe generically. |
| Slow / timeout | Normal is 20–60 s per image; reduce `-Count`; run up to ~3 jobs in parallel. |
| ChatGPT usage limit | Wait for the reset; optional paid kie.ai backup if the user set a key. |

## 16. Sources (checked 2026-12-09)

- OpenAI Cookbook, image-gen models prompting guide: https://developers.openai.com/cookbook/examples/multimodal/image-gen-models-prompting-guide
- OpenAI API image prompting guide: https://developers.openai.com/api/docs/guides/image-prompting
- OpenAI API image generation guide (sizes, limitations): https://developers.openai.com/api/docs/guides/image-generation
- Codex image generation docs: https://learn.chatgpt.com/docs/image-generation
- Codex tool source: https://github.com/openai/codex/tree/main/codex-rs/ext/image-generation
- OpenAI Academy, image generation: https://openai.com/academy/image-generation
- ChatGPT Images 2.0 / 2.5 / 2.6 announcements: https://openai.com/index/introducing-chatgpt-images-2-0/ ·
  https://openai.com/index/introducing-chatgpt-images-2-5/ · https://openai.com/index/introducing-images-2-6/
- OpenAI usage policies: https://openai.com/policies/usage-policies/
- Practitioner tests: Kittl review (https://www.kittl.com/blogs/kittl-review-gpt-image-2-0/),
  Everypixel benchmark (https://research.everypixel.com/gpt-image-2-0/)
- Our own tests (RO diacritics, Cyrillic, 9:16, 3:1, transparency, edit/translation,
  product reference): all passed on the first try.
