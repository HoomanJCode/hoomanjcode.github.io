<div align="center">

```
    ╭─────────────────────────────────────────╮
    │                                         │
    │      ✦  H O O M A N   J A L A P O U R  │
    │                                         │
    │         ◈  World Builder  ◈             │
    │                                         │
    │    ┌───────────────────────────────┐    │
    │    │  ▄▄▄  ▄▄▄ ▄▄▄▄▄ ▄▄▄  ▄▄▄▄▄  │    │
    │    │ █   █ █   █     █   █ █      │    │
    │    │ █▄▄▄█ █   █▄▄   █   █ █▄▄    │    │
    │    │ █   █ █   █     █   █ █      │    │
    │    │ █   █ █▄▄ █▄▄▄▄ █▄▄▄█ █▄▄▄▄  │    │
    │    └───────────────────────────────┘    │
    │                                         │
    │    Indie Game Dev · Software Engineer   │
    │       Generative Artist · Creator       │
    │                                         │
    ╰─────────────────────────────────────────╯
```

![Portfolio](https://img.shields.io/badge/🌐_Portfolio-hooman.jlpr.ir-07090d?style=for-the-badge&labelColor=07090d)
![GitHub](https://img.shields.io/badge/🐙_GitHub-HoomanJCode-333?style=for-the-badge&logo=github&logoColor=white)
![LinkedIn](https://img.shields.io/badge/💼_LinkedIn-hooman_jalalpoor-0077b5?style=for-the-badge&logo=linkedin&logoColor=white)
![itch.io](https://img.shields.io/badge/🎮_itch.io-hoomanj-fa5c5c?style=for-the-badge&logo=itchdotio&logoColor=white)

<br/>

**Shaping playful systems into emotional experiences.**

*From a single line of code to a whole universe of rules — where engineering becomes expression.*

<br/>

![Hero](https://raw.githubusercontent.com/HoomanJCode/hoomanjcode.github.io/master/og-image.png)

</div>

---

## ✨ What This Is

A **static generative portfolio** built with love, code, and cosmic dust.

Every visual element is **procedurally generated** — no images, no assets, just pure code creating art in real-time. The Three.js planet, the scroll animations, the particle systems — all born from algorithms.

---

## 🎨 Visual Features

<table>
<tr>
<td align="center" width="33%">

### 🌍 Hero Planet & Flight
**Three.js** procedural planet, orbiting project worlds, and a desktop-only third-person flying saucer

</td>
<td align="center" width="33%">

### 🔮 FxPlanet
**Canvas 2D** generative planet art — unique every 5 seconds with layered noise

</td>
<td align="center" width="33%">

### ⚡ Chaos Balls
**Physics simulation** — balls moving, colliding, bouncing off walls in real-time

</td>
</tr>
</table>

At the top of the portfolio on desktop, press **W**, **A**, **S**, or **D** to pull away from the hero planet and enter flight mode. Hold **W** to fly forward (**S** reverses); hold **Shift** with thrust or lift to move faster. Click in flight to lock the mouse; the reticle wraps across the left and right screen edges as you aim. Press **F** for a short-range ship shockwave (6-second recharge) or **Space** for a planet-centered shockwave (12-second recharge); both clear enemies and hostile shots in their range. Enemies have a rare chance to drop collectible weapon upgrades for faster bolts, heavier bolts, spread shot, or faster firing. The HUD lists each weapon upgrade level and both shockwave recharge states. Releasing thrust stops the saucer and switches off its engine glow. **A/D** turn and bank it in place, the **mouse** aims through a full half turn, **E/Q** move up or down, and **left click** fires paired energy bolts along the current aim (hold to fire continuously). The rim emitters follow the ship's aim while the saucer disc spins independently. Hostile fighter ships arrive from beyond the map around the planet in waves, attack once they reach firing range, and grow in number each wave; destroy them before the planet runs out of health. Both the ship and planet have health bars, and enemies take time to reach firing range. A no-fly boundary keeps the saucer at a safe distance from the planet. A distant sun appears as a glowing point on the 3D flight sky, provides warm directional light, and stays out of reach. The saucer spins faster while maneuvering. Press **Escape** to return to the portfolio. Flight mode is disabled on touch devices.

---

## 🛠️ Tech Stack

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│   🎮 Three.js          →  Procedural planet, stars & ship   │
│   🖼️ Canvas 2D         →  FxPlanet generative art           │
│   ⚛️ Vanilla JS        →  Physics, scroll, animations       │
│   🎨 Pure CSS          →  Responsive design, animations     │
│   🚀 GitHub Actions    →  Static releases to the VPS         │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

**Zero frameworks. Zero build steps. Just code.**

---

## 🚀 Quick Start

### Clone & Run

```bash
git clone https://github.com/HoomanJCode/hoomanjcode.github.io.git
cd hoomanjcode.github.io
python3 -m http.server 4173
```

Then open **http://localhost:4173** 🎉

> 📡 *Three.js is vendored locally (vendor/three), so the 3D scene works offline.*

## Production deployment

The portfolio is served by its dedicated container at `hooman.jlpr.ir`. A
profile-only GitHub Actions workflow deploys revisions from `master`; it does
not run Charsu's Compose release. See [DEPLOYMENT.md](DEPLOYMENT.md) for the
workflow, restricted VPS access, and secret setup.

---

## 📁 Project Architecture

```
hoomanjcode.github.io/
│
├── 🌐 index.html            ← Homepage
├── 📄 projects/             ← 14 project detail pages
│
├── 🎨 css/
│   ├── main.css             ← Global dark design system
│   ├── project-page.css     ← Project detail page styles
│   └── projects/            ← Per-project visuals (impasse, chaos, fxplanet)
│
├── ⚡ js/
│   ├── app.js               ← Homepage logic (scroll, reveals, scene colors)
│   ├── scene.js             ← Three.js hero scene & flight mode
│   ├── project-page.js      ← Project page renderer
│   ├── theme.js            ← Sets the dark-only theme
│   ├── projects.js          ← Homepage project list logic
│   ├── project-data.js      ← All project content
│   └── components/          ← Per-project canvas animations
│
├── 🛠️ tools/                ← Node build scripts
│   ├── generate-favicons.js ← SVG → PNG favicon generator
│   ├── generate-og-image.js ← Open Graph image generator
│   └── lib/png.js           ← Shared PNG encoder
│
├── 🖼️ assets/
│   ├── images/              ← favicons, og-image, map tile
│   └── projects/            ← Project media
│
├── 📦 vendor/               ← Third-party (fonts, three.js)
└── 📦 site.webmanifest     ← PWA manifest
```

---

## 🎯 Featured Projects

| Project | Type | Description | Link |
|---------|------|-------------|------|
| **Impasse** | 🎮 Game | 2D isometric puzzle-action — *Winner of Isfahan University Game Dev Camp* | [Play →](https://hoomanj.itch.io/impasse) |
| **Balls of Chaos** | 🎮 Game Jam | Bullet-hell survival — 100 seconds of mayhem | [Play →](https://madzaa.itch.io/balls-of-chaos) |
| **FxPlanet** | 🎨 Generative Art | 2000 unique planets via noise algorithms | [View →](https://www.fxhash.xyz/generative/slug/fxplanet) |

---

## 🌟 More Experiments

<table>
<tr>
<td><a href="https://github.com/HoomanJCode/HEcsGravitySim">HEcsGravitySim</a></td>
<td><a href="https://hoomanj.itch.io/rainy-cloud">Rainy Cloud</a></td>
<td><a href="https://github.com/HoomanJCode/ConcurrentTools-Package">ConcurrentTools</a></td>
</tr>
<tr>
<td><a href="https://github.com/HoomanJCode/MenuView-Package">MenuView</a></td>
<td><a href="https://github.com/HoomanJCode/V2Portal">V2Portal</a></td>
<td><a href="https://github.com/HoomanJCode/ProxyTuner">ProxyTuner</a></td>
</tr>
</table>

---

## 🎨 Design Philosophy

```
    ╭──────────────────────────────────────────╮
    │                                          │
    │   "Technology is my raw material."       │
    │                                          │
    │   From a single line of code to a        │
    │   whole universe of rules, I look for    │
    │   the point where engineering becomes    │
    │   expression.                            │
    │                                          │
    ╰──────────────────────────────────────────╯
```

- **Procedural > Static** — Every visual is generated, not designed
- **Performance First** — IntersectionObserver, requestAnimationFrame, reduced motion support
- **Accessible** — ARIA labels, keyboard navigation, screen reader friendly
- **Responsive** — Works on mobile, tablet, and desktop

---

## 📊 Performance

```
┌────────────────────────────────────────┐
│  ⚡ Lighthouse Scores                   │
│                                        │
│  Performance    ████████████████  98    │
│  Accessibility  ████████████████  100   │
│  Best Practices ████████████████  100   │
│  SEO            ████████████████  100   │
│                                        │
└────────────────────────────────────────┘
```

---

## 📬 Contact

<div align="center">

**Let's build something strange together.**

[![Email](https://img.shields.io/badge/📧_Email-hooman.jalalpoor@gmail.com-D14836?style=for-the-badge&logo=gmail&logoColor=white)](mailto:hooman.jalalpoor@gmail.com)
[![GitHub](https://img.shields.io/badge/🐙_GitHub-HoomanJCode-333?style=for-the-badge&logo=github&logoColor=white)](https://github.com/HoomanJCode)
[![LinkedIn](https://img.shields.io/badge/💼_LinkedIn-hooman_jalalpoor-0077b5?style=for-the-badge&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/hooman-jalalpoor/)
[![itch.io](https://img.shields.io/badge/🎮_itch.io-hoomanj-fa5c5c?style=for-the-badge&logo=itchdotio&logoColor=white)](https://hoomanj.itch.io/)
[![fxhash](https://img.shields.io/badge/✦_fxhash-Parallax_Rendering-213FF4?style=for-the-badge)](https://www.fxhash.xyz/u/Parallax%20Rendering)

</div>

---

<div align="center">

```
    ╭─────────────────────────────────────────╮
    │                                         │
    │   Built with curiosity ✦ Isfahan        │
    │                                         │
    ╰─────────────────────────────────────────╯
```

![Stars](https://img.shields.io/github/stars/HoomanJCode/hoomanjcode.github.io?style=social)
![Forks](https://img.shields.io/github/forks/HoomanJCode/hoomanjcode.github.io?style=social)

</div>
