# ChatGPT Images: skill pentru Claude Code și Codex

Lucrezi în Claude Code la un site, un magazin sau o reclamă și ai nevoie de o poză? Scrii în chat ce vrei, iar
skill-ul o face cu **ChatGPT Images** și o salvează direct în proiect, la mărimea corectă: bannere, reclame
Facebook/Instagram/TikTok, poze de produs, fundal transparent, thumbnail-uri YouTube, traducerea textului de pe
un banner.

Folosește **abonamentul ChatGPT Plus (20 $/lună)**, fără cheie API. [English below](#english).

**Cum lucrează:** Claude Code scrie descrierea → pornește Codex în fundal, pe același PC → ChatGPT Images face
imaginea → Claude verifică textul, o salvează în proiect și lucrează mai departe. Tu nu deschizi nimic altceva.

## Ce îți trebuie

- Windows 10 sau 11
- [Aplicația ChatGPT / Codex](https://chatgpt.com/codex) instalată și conectată cu contul tău ChatGPT
- Un abonament care include imagini în Codex, de exemplu Plus. Planul gratuit nu le include.
- Claude Code: în terminal sau în tab-ul Code din aplicația Claude. În chat-ul obișnuit claude.ai nu merge.
  Dacă lucrezi direct în Codex, nu ai nevoie de Claude.

## Instalare în Claude Code

Deschide PowerShell (Start → scrie „PowerShell”), lipește comanda și apasă Enter:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/danielwork696/chatgpt-images-skill/main/install.ps1))) -Target claude
```

Apoi **deschide un chat nou** în Claude Code și scrie normal:

- `Fă-mi un banner 1920x640 pentru magazin cu textul "REDUCERI DE IARNĂ −30%" și butonul "Cumpără acum"`
- `Pune o poză potrivită pe prima pagină a site-ului, cu loc liber în stânga pentru titlu`
- `Pune produsul din img/ceas.jpg pe fundal alb, 1200x1200`
- `Tradu textul de pe img/banner.jpg în rusă, restul lasă neschimbat`

Ca să fii sigur că folosește skill-ul, începe mesajul cu `/chatgpt-images`. Dacă Claude cere voie să ruleze
scriptul, aprobă. O imagine durează de obicei între 20 și 80 de secunde.

## Instalare în Codex

Lipește în Codex mesajul de mai jos, aprobă descărcarea, apoi deschide un chat nou:

```text
$skill-installer install https://github.com/danielwork696/chatgpt-images-skill/tree/main/skills/chatgpt-images
```

Sau din PowerShell:

```powershell
irm https://raw.githubusercontent.com/danielwork696/chatgpt-images-skill/main/install.ps1 | iex
```

În Codex începe mesajul cu `$chatgpt-images`, de exemplu: `$chatgpt-images Fă-mi un banner pentru magazin`.

### Ca să pornească singur în Codex (o singură dată)

Codex are și un skill propriu, `imagegen`, pe care îl alege des dacă nu numești unul. Ca să-l folosească mereu pe
acesta, lipește în Codex:

```text
Adaugă la sfârșitul fișierului AGENTS.md din folderul meu .codex, fără să schimbi restul, linia:
For every image request (create or edit), use the chatgpt-images skill, not imagegen.
```

## Instalare manuală

Descarcă [arhiva ZIP](https://github.com/danielwork696/chatgpt-images-skill/archive/refs/heads/main.zip) și copiază
folderul `skills\chatgpt-images` în:

- Claude Code: `C:\Users\<numele tău>\.claude\skills\`
- Codex: `C:\Users\<numele tău>\.agents\skills\`

Skill-ul este global: merge în orice proiect. Dacă nu apare într-un chat nou, repornește aplicația.

## Bine de știut

- **Limite:** imaginile consumă limita Codex din abonament, de circa 3–5 ori mai repede decât mesajele text. Când
  se termină, aștepți resetarea.
- **Verifică textul și prețurile** de pe imagine înainte să o publici.
- **Rezervă plătită, opțională:** dacă vrei, poți seta propria cheie [kie.ai](https://kie.ai) cu
  `scripts\set-kie-key.ps1`. Fără cheie nu se trimite și nu se plătește nimic acolo.

## Actualizare și ștergere

- Actualizare: rulează din nou aceeași comandă PowerShell. Versiunea veche se păstrează în
  `%LOCALAPPDATA%\chatgpt-images\backup`.
- Ștergere: șterge folderul `chatgpt-images` din `.claude\skills\` (Claude Code), `.agents\skills\` sau
  `.codex\skills\` (Codex), toate în `C:\Users\<numele tău>\`. Dacă ai adăugat linia în `AGENTS.md`, șterge-o și pe ea.

---

## English

Working in Claude Code on a site, shop or ad and need a picture? Ask in the chat: this skill makes it with ChatGPT
Images through the Codex app on the same PC and saves it into your project. It uses your ChatGPT subscription (Plus
or another plan with image generation in Codex); no API key. Windows, with the ChatGPT/Codex app installed and signed in.

**Claude Code:** run this in PowerShell, then open a new chat and just ask (or start with `/chatgpt-images`).

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/danielwork696/chatgpt-images-skill/main/install.ps1))) -Target claude
```

**Codex:** paste this into Codex, open a new chat, then ask with `$chatgpt-images …`.

```text
$skill-installer install https://github.com/danielwork696/chatgpt-images-skill/tree/main/skills/chatgpt-images
```

To have it start in Codex without the prefix, add this line to `~/.codex/AGENTS.md`:

```text
For every image request (create or edit), use the chatgpt-images skill, not imagegen.
```

Images use your plan's Codex limits about 3–5× faster than text turns. The kie.ai backup is optional, paid, and off
unless you set your own key.

---

Proiect independent, neafiliat cu OpenAI. / Independent project, not affiliated with OpenAI.
