# Ready-made briefs (copy, then fill in)

Each recipe = the brief, plus the flags for `scripts/gen-image.ps1` (Claude Code path).
In Codex, use the same brief with the built-in `image_gen` tool: `-Aspect` becomes the first line
(`Canvas: 16:9 aspect ratio`), `-Ref` = attached images, `-Transparent` = the tool option, and `-Size` goes to
`scripts/save-image.ps1`.
Replace `<…>`. Delete lines you don't need. Keep text short and quoted exactly.
The labeled lines are scaffolding, not a closed schema: add a line when it helps.

Contents:
1. Website hero (photo, no text) · 2. Website hero with headline + CTA · 3. Promo / sale banner (RO + RU)
4. E-commerce product on white · 5. Product lifestyle shot · 6. Transparent product cutout
7. Category / collection tile · 8. Facebook / Instagram feed ad · 9. Story / Reels / TikTok ad
10. YouTube thumbnail · 11. Blog header / OG image · 12. Logo concept · 13. Infographic / how-it-works
14. Icon / feature illustration set · 15. Team / about-us lifestyle · 16. Poster / flyer
Edits: E1 background replacement · E2 translate text in an existing creative · E3 seasonal variant
E4 consistent series with the same product/character · E5 retouch / remove object · E6 put product into scene

---

## 1. Website hero — photo, no text (text goes in HTML)
Flags: `-Aspect 16:9 -Size 1920x1080 -Out <site>\img\hero.jpg`
```
Use case: photorealistic-natural
Asset type: full-width website hero background; headline and buttons are added later in HTML on the LEFT half
Primary request: <what the business is about, e.g. "a family-run travel agency: happy couple on a sunny Mediterranean terrace">
Scene/backdrop: <place, time of day, season>
Subject: <who/what, what they are doing>
Style/medium: photorealistic editorial photography, natural colors, high detail
Composition/framing: wide shot; main subject in the right third; left 45% calm, low-detail and slightly darker so white text stays readable
Lighting/mood: <soft golden-hour light / bright airy daylight>; <mood>
Color palette: <brand colors, e.g. "accents of deep teal #0F6E74 and warm sand">
Constraints: no text, no logos, no watermark; nothing important near the edges (it will be cropped on mobile)
```

## 2. Website hero WITH headline + CTA baked in (landing pages, email headers)
Flags: `-Aspect 16:9 -Size 1920x1080`
```
Use case: ads-marketing
Asset type: landing-page hero banner with text
Scene/backdrop: <…>
Subject: <…> on the right half
Style/medium: <photorealistic commercial photography | clean 3D render | flat vector illustration>
Composition/framing: text block on the left half, vertically centered, generous margins; subject on the right
Text (verbatim, render each exactly once, correct Romanian diacritics):
  Headline: "<max ~6 words>" — large, bold, white geometric sans-serif
  Subline: "<max ~10 words>" — medium weight, white, under the headline
  Button: "<2–3 words>" — <brand color> rounded rectangle, white bold text, under the subline
Color palette: <…>
Constraints: no other text, no logos, no watermark; strong contrast between text and background
```

## 3. Promo / sale banner (bilingual RO + RU)
Flags: `-Aspect 16:9` (site slider) or `-Aspect 3:1 -Size 1920x640` (slim strip)
```
Use case: ads-marketing
Asset type: e-shop promo banner for <season/event>
Scene/backdrop: <festive / seasonal scene matching the offer>
Subject: <products in the offer, e.g. "stack of wrapped gift boxes">
Style/medium: photorealistic commercial product photography
Composition/framing: products in the right third; text on the left with clean negative space
Lighting/mood: <warm, premium, festive>
Text (verbatim, exactly as written, correct diacritics and Cyrillic):
  Headline (Romanian, large bold white sans-serif): "<REDUCERI DE IARNĂ −30%>"
  Subline (Russian, medium white): "<Зимние скидки −30%>"
  Button (white rounded rectangle, dark text): "<Cumpără acum>"
Constraints: no other text, no logos, no watermark
```
Tested: renders Romanian diacritics and Cyrillic correctly in one image.

## 4. E-commerce product on pure white (marketplace / catalog)
Flags: `-Aspect 1:1 -Size 1200x1200 -Out …jpg` (use `-Ref <real product photo>` when the product exists!)
```
Use case: product-mockup
Asset type: e-commerce catalog photo, marketplace compliant
Input images: Image 1: the real product — keep it IDENTICAL (shape, proportions, colors, label, logo, text on the product)
Primary request: the product from Image 1 on a pure white background (#FFFFFF)
Style/medium: professional studio packshot, ultra sharp, true-to-life colors
Composition/framing: product centered, three-quarter view, occupies ~80% of the frame, even padding
Lighting/mood: soft diffused softbox light, subtle natural shadow directly under the product
Constraints: pure white seamless background, no props, no added text, no watermark; do not redesign or "improve" the product
```

## 5. Product lifestyle shot
Flags: `-Aspect 4:5 -Size 1080x1350` (social) or `-Aspect 3:2` (site)
```
Use case: product-mockup
Asset type: lifestyle product photo for <site section / social post>
Input images: Image 1: real product (keep identical)
Scene/backdrop: <realistic context where the product is used, e.g. "bright Scandinavian living room, oak table">
Subject: the product from Image 1 <in use / on the table>, <optional: hands of a person holding it, natural pose>
Style/medium: photorealistic lifestyle photography, 50mm lens, shallow depth of field
Composition/framing: product is the clear hero, sharp; background softly blurred
Lighting/mood: natural window light, <cozy / fresh / premium>
Constraints: keep product shape, colors, label exactly as Image 1; no extra brands, no text, no watermark
```

## 6. Transparent product cutout (to place on colored site sections)
Flags: `-Aspect 1:1 -Transparent -Out …png` (always PNG)
```
Use case: product-mockup
Asset type: transparent PNG cutout for a website
Subject: <product>, <angle>
Style/medium: clean photorealistic studio render
Composition/framing: centered, full product visible, generous padding
Constraints: transparent background; crisp clean edges; no shadow plate, no floor, no text, no logos, no watermark
```
Check `has_alpha: true` in the script output. If it came back opaque, retry once; else generate on a flat
pure-green (#00FF00) background and remove it with the Codex helper:
`python "$env:USERPROFILE\.codex\skills\.system\imagegen\scripts\remove_chroma_key.py" --help`

## 7. Category / collection tile
Flags: `-Aspect 4:5` or `-Aspect 1:1`
```
Use case: product-mockup
Asset type: category tile for an online shop grid (all tiles must look like one set)
Subject: <3–5 representative items of the category, e.g. "kitchen appliances: kettle, toaster, blender">
Style/medium: <consistent style for the whole set, e.g. "soft pastel studio background, top-down flat lay, photorealistic">
Composition/framing: items grouped in the center, lower 25% calm for a label added in HTML
Color palette: background <hex> (same for every tile in the set)
Constraints: no text, no logos, no watermark
```
For a set: write ONE style block and reuse it word-for-word in every tile brief; change only `Subject`.

## 8. Facebook / Instagram feed ad
Flags: feed `-Aspect 4:5 -Size 1080x1350`; square `-Aspect 1:1 -Size 1080x1080`; link ad `-Size 1200x628`
```
Use case: ads-marketing
Asset type: <Facebook/Instagram> feed ad for <product/service>, audience: <who>, goal: <clicks/sales/leads>
Scene/backdrop: <…>
Subject: <…>
Style/medium: <scroll-stopping photorealistic | bold flat illustration | 3D render>
Composition/framing: one clear focal point; headline in the top area; product/benefit visible at a glance
Text (verbatim, exactly once each):
  Headline: "<≤6 words>" — huge bold <color> sans-serif
  Offer badge: "<−30% / 199 lei / GRATUIT>" — <shape + color>
Constraints: text covers less than ~20% of the image; no other text, no logos, no watermark
```

## 9. Story / Reels / TikTok vertical ad
Flags: `-Aspect 9:16 -Size 1080x1920`
```
Use case: ads-marketing
Asset type: vertical 9:16 story ad
Scene/backdrop: <…>
Subject: <…> in the middle/lower-middle
Composition/framing: keep the top 14% and bottom 20% free of text and key elements (platform UI safe zones)
Text (verbatim): Headline "<…>" (upper-middle, large bold); optional badge "<…>"
Constraints: no other text, no logos, no watermark
```
Tested: Cyrillic headline + price badge render correctly in 9:16.

## 10. YouTube thumbnail
Flags: `-Aspect 16:9 -Size 1280x720`
```
Use case: ads-marketing
Asset type: YouTube thumbnail, must read at small size on a phone
Subject: <expressive person (not a real celebrity) / object> on one side, large and close-up
Style/medium: high-contrast, saturated, crisp photo-illustration
Composition/framing: max 3 visual elements; subject on the right, text on the left
Text (verbatim): "<2–4 WORDS>" — huge bold white letters with thick black outline
Constraints: no other text, no logos, no watermark
```

## 11. Blog header / Open Graph share image
Flags: `-Aspect 16:9 -Size 1200x630`
```
Use case: photorealistic-natural | stylized-concept
Asset type: blog article header and social share preview (OG image)
Primary request: visual metaphor for "<article topic>"
Style/medium: <editorial photo | clean modern illustration in brand colors>
Composition/framing: wide, centered subject, safe margins (platforms crop the edges)
Constraints: no text (title is shown by the platform), no logos, no watermark
```

## 12. Logo concept (exploration — final logo should be redrawn as SVG)
Flags: `-Aspect 1:1 -Count 3`
```
Use case: logo-brand
Asset type: logo concept for <business, what it does, audience>
Primary request: <symbol idea> + wordmark
Text (verbatim): "<Brand Name>" — spell: <B-R-A-N-D>
Style/medium: flat vector logo, solid colors, minimal, works in one color and at 32px
Color palette: <1–2 colors with hex>
Composition/framing: centered on plain white, generous margin
Constraints: original design, no gradients, no mockup, no 3D, no extra text, no watermark
```

## 13. Infographic / "how it works" / steps
Flags: `-Aspect 2:3` (vertical) or `-Aspect 16:9` (slide)
```
Use case: infographic-diagram
Asset type: <infographic for site section / social carousel slide>
Primary request: <process/topic>, audience: <customers>
Style/medium: clean flat vector infographic, consistent icon style, brand colors <…>
Composition/framing: <N> numbered steps, top-to-bottom (or left-to-right), arrows between steps, lots of whitespace
Text (verbatim, Romanian with correct diacritics):
  Title: "<…>"
  Step 1: "<≤4 words>"
  Step 2: "<≤4 words>"
  Step 3: "<≤4 words>"
Constraints: only the text listed above, large readable labels, no tiny text, no watermark
```
Max ~5 steps and ~25 words total per image; longer content → split into several images or use HTML.

## 14. Icon / feature illustration set
Flags: `-Aspect 1:1 -Transparent` (one run per icon, same style block)
```
Use case: stylized-concept
Asset type: feature icon <k of N> for a website (all icons must match)
Subject: <concept, e.g. "fast delivery: small truck with motion lines">
Style/medium: <e.g. "soft 3D clay icon, rounded shapes, subtle shading"> — identical style for the whole set
Color palette: <primary hex>, <secondary hex>, white
Composition/framing: single centered object, generous padding, front 3/4 view
Constraints: transparent background, no text, no watermark
```
Simple line/flat icons are better done as SVG code — use this only for illustrated/3D icons.

## 15. Team / about-us lifestyle (generic people, not real persons)
Flags: `-Aspect 3:2`
```
Use case: photorealistic-natural
Asset type: "about us" section photo
Subject: <N> friendly professionals <ages, diverse>, <activity, e.g. "discussing a travel brochure with a client">
Scene/backdrop: <modern bright office in Chișinău / shop interior>
Style/medium: candid photorealistic photo, natural skin texture, 35mm lens
Lighting/mood: soft daylight, warm, trustworthy
Constraints: natural poses and hands, no text, no logos, no watermark
```

## 16. Poster / flyer (print or social)
Flags: `-Aspect 2:3` (A-series is ~1:1.41 → use `-Aspect 3:4` / `-Size 2480x3508` only for drafts; print needs vector)
```
Use case: ads-marketing
Asset type: event poster
Scene/backdrop: <…>
Style/medium: <bold Swiss typographic poster | retro illustration | photo collage>
Composition/framing: clear hierarchy — title top, visual center, details bottom
Text (verbatim, each exactly once):
  Title: "<…>"
  Date/place: "<12 decembrie 2026 · Chișinău>"
  CTA: "<…>"
Constraints: no other text, no watermark
```

---

# Edits (`-Ref <image> -Edit`)

## E1. Replace background, keep product
```
Use case: precise-object-edit
Primary request: replace ONLY the background with <new backdrop>
Constraints: keep the product exactly unchanged (shape, edges, colors, label, reflections); match lighting and add a natural contact shadow; no text, no watermark
```

## E2. Translate the text in an existing creative (RO ↔ RU ↔ EN)
```
Use case: text-localization
Primary request: replace ONLY these texts:
  "<old 1>" -> "<new 1>"
  "<old 2>" -> "<new 2>"
Constraints: change only the text; keep typography style, size, color, position, button shapes; keep the photo and composition exactly unchanged; no extra text
```
Tested: RO → RU translation of a banner works.

## E3. Seasonal / color variant of an existing visual
```
Use case: lighting-weather | style-transfer
Primary request: make it <winter evening with gentle snow / summer bright daylight / Black Friday dark theme>
Constraints: keep composition, products, people and text unchanged; change only atmosphere, lighting and decorations
```

## E4. Consistent series (same product/character in many images)
Pass the anchor image as `-Ref` every time, with `-RefRole "anchor: keep identical"`, and repeat:
```
Constraints: do not redesign <the product/character>; keep shape, proportions, colors, materials, label/face and outfit identical to Image 1; only the scene and pose change
```

## E5. Retouch / remove an object
```
Use case: precise-object-edit
Primary request: remove <the cable / the person in the background / the price sticker>
Constraints: fill naturally with the surrounding texture; keep everything else pixel-identical in look; no new objects
```

## E6. Put a real product into a new scene (compositing)
Flags: `-Ref "product.jpg,scene.jpg" -RefRole "product to insert, keep identical|base scene"`
```
Use case: compositing
Primary request: place the product from Image 1 on <the table> in Image 2
Constraints: keep Image 2 framing; match perspective, scale, light direction and shadows; product identical to Image 1; no extra elements
```
