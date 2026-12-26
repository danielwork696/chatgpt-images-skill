# ChatGPT Images: skill pentru Codex și Claude Code

Scrii ce imagine îți trebuie, iar skill-ul pregătește descrierea, o generează cu **ChatGPT Images**, verifică
textul și o salvează la dimensiunea corectă: bannere, reclame Facebook/Instagram/TikTok, poze de produs,
fundal transparent, thumbnail-uri YouTube, traducerea textului de pe un banner.

Merge cu **abonamentul ChatGPT Plus (20 $/lună)**, fără cheie API. [English below](#english).

## Ce îți trebuie

- Windows 10 sau 11
- [Aplicația ChatGPT / Codex](https://chatgpt.com/codex) instalată și conectată cu contul tău ChatGPT
- Un abonament care include imagini în Codex, de exemplu Plus. Planul gratuit nu le include.

## Instalare în Codex

### Varianta 1: cea mai simplă

Deschide Codex, lipește mesajul de mai jos și aprobă descărcarea:

```text
$skill-installer install https://github.com/danielwork696/chatgpt-images-skill/tree/main/skills/chatgpt-images
```

### Varianta 2: din PowerShell

Deschide PowerShell (Start → scrie „PowerShell”) și lipește:

```powershell
irm https://raw.githubusercontent.com/danielwork696/chatgpt-images-skill/main/install.ps1 | iex
```

### Varianta 3: manual

Descarcă [arhiva ZIP](https://github.com/danielwork696/chatgpt-images-skill/archive/refs/heads/main.zip) și copiază
folderul `skills\chatgpt-images` în `C:\Users\<numele tău>\.agents\skills\`.

După instalare **deschide un chat nou**. Dacă skill-ul nu apare, repornește aplicația. El este global: merge în
orice proiect.

## Cum îl folosești

Începe mesajul cu `$chatgpt-images` și scrie ce vrei:

- `$chatgpt-images Fă-mi un banner 1920x640 pentru magazin cu textul "REDUCERI DE IARNĂ −30%" și butonul "Cumpără acum"`
- `$chatgpt-images Pune produsul din poza asta pe fundal alb, 1200x1200` (atașează poza)
- `$chatgpt-images Tradu textul de pe bannerul acesta în rusă, restul lasă neschimbat`
- `$chatgpt-images Fă o reclamă Instagram 1080x1350 pentru cafea, fără text`

Când Codex cere voie să salveze imaginea în proiect, apasă Allow.

### Ca să pornească singur (recomandat, o singură dată)

Codex are și un skill propriu, `imagegen`, pe care îl alege des dacă nu numești unul. Ca să-l folosească mereu pe
acesta, lipește în Codex:

```text
Adaugă la sfârșitul fișierului AGENTS.md din folderul meu .codex, fără să schimbi restul, linia:
For every image request (create or edit), use the chatgpt-images skill, not imagegen.
```

Apoi deschide un chat nou și scrie normal, de exemplu: `Fă-mi un banner pentru magazin`.

## Bine de știut

- **Limite:** imaginile consumă limita Codex din abonament, de circa 3–5 ori mai repede decât mesajele text. Când
  se termină, aștepți resetarea.
- **Verifică textul și prețurile** de pe imagine înainte să o publici.
- **Rezervă plătită, opțională:** dacă vrei, poți seta propria cheie [kie.ai](https://kie.ai) cu
  `scripts\set-kie-key.ps1`. Fără cheie nu se trimite și nu se plătește nimic acolo.

## Actualizare și ștergere

- Actualizare: rulează din nou comanda PowerShell de la varianta 2. Versiunea veche se păstrează în
  `%LOCALAPPDATA%\chatgpt-images\backup`.
- Ștergere: șterge folderul `chatgpt-images` din `C:\Users\<numele tău>\.agents\skills\` sau, dacă ai folosit
  varianta 1, din `C:\Users\<numele tău>\.codex\skills\`. Dacă ai adăugat linia în `AGENTS.md`, șterge-o și pe ea.

## Pentru Claude Code

Skill-ul merge și în Claude Code, pe un PC unde este instalat și conectat Codex. Descarcă arhiva ZIP, dezarhiveaz-o,
deschide PowerShell în folderul ei și rulează:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Target claude
```

---

## English

A skill that lets Codex (and Claude Code on Windows) make banners, ads, product photos, transparent cutouts and
image edits with ChatGPT Images. It uses your ChatGPT subscription (Plus or another plan with image generation in
Codex); no API key.

Install: paste this into Codex, then open a new chat.

```text
$skill-installer install https://github.com/danielwork696/chatgpt-images-skill/tree/main/skills/chatgpt-images
```

Or in PowerShell:

```powershell
irm https://raw.githubusercontent.com/danielwork696/chatgpt-images-skill/main/install.ps1 | iex
```

Then ask: `$chatgpt-images Make a 1920x1080 hero image for my coffee shop, empty space on the left`.

To have it start without the `$chatgpt-images` prefix, add this line to `~/.codex/AGENTS.md`:

```text
For every image request (create or edit), use the chatgpt-images skill, not imagegen.
```

Images use your plan's Codex limits about 3–5× faster than text turns. The kie.ai backup is optional, paid, and off
unless you set your own key.

---

Proiect independent, neafiliat cu OpenAI. / Independent project, not affiliated with OpenAI.
