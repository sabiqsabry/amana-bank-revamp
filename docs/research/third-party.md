# Third-party resources: what we used and how

Reviewed 24 and 25 December 2026 from read-only copies; licences were read from the files. This is an engineering review,
not legal advice.

**Principle.** Design guides and skill repositories were used as process references: their rules informed design and
screen reviews, and nothing from them is copied into the shipped code. What ships is permissively licensed runtime
libraries, OFL fonts and original artwork, listed at the end.

| Resource | Licence (from file) | Decision | What it changed in this project |
|---|---|---|---|
| taste-skill | MIT | Process | Dashboard and typography rules; metric-hierarchy checks. Its Stop hook was **not** installed |
| impeccable | Apache-2.0 | Process | One type family, no side stripes, no nested cards, interaction states |
| awesome-design-md | MIT repo, **50 of 134 files under a no-redistribution licence** | Reference only, nothing copied | Informed the layout of the design documents |
| unslop | CC BY 4.0 | Process | Slop audit used in the checklist (direction.md §11). Credit given here |
| hallmark | MIT | Process | Floor rules, states matrix, dark-mode checks |
| emilkowalski/skills | MIT | Process | Press scale 0.97, hover gating, no tap highlight, 16 px inputs, durations and easings |
| open-design | Apache-2.0 | Process, `craft/` rules only | RTL and multi-script checks, form states. Telemetry never enabled |
| ponytail | MIT | Not needed | Coding style aid only |
| astryx | MIT, React-only, beta | Pattern only, library not adopted | Its `Section` and `MetadataList` ideas: one surface per titled section; label on the left, value on the right in review and receipt screens |
| gsap-skills / GSAP | Skills MIT; GSAP "Standard No Charge" licence | **Used on the web** | `useGSAP` and `ScrollTrigger` collapse the overview hero. The licence is GreenSock's own, not open source: check it before any hand-over |
| Lenis | MIT | **Used on the web** | Smooth wheel scrolling on the page only; dialogs and menus are excluded and it is off with reduced motion |
| liquid-glass-js | MIT | Idea only, library not used | The library screenshots the page into a texture. Its rim highlight and blur were rebuilt natively on the navigation capsule only |
| higgsfield skills | MIT text; service terms bar financial account numbers and train on inputs | Not used | Its terms do not suit banking material |
| hyperframes | Apache-2.0 | Not used | No video work has been made |
| remotion | Source-available, eligibility depends on team size | Not used | No video work has been made |
| competitive-ads-extractor | Unclear origin; scrapes ad libraries | Not used | Not relevant |
| Deep-Research-skills | MIT | Process | Structure of the research phase |
| app-design-tips (App Designer, Duo Designer) | No licence file | Process only; nothing copied | Direction exploration, slop scan and critique rubric. Duo Designer sends images to a third party, so no bank screens were given to it. Apple fonts and SF Symbols are not used |

## Code and assets that ship

| Item | Licence | Where |
|---|---|---|
| Flutter SDK, `flutter_svg`, `shared_preferences` | BSD-3 / MIT | mobile |
| `lucide_icons_flutter`, `lucide-react` | ISC | mobile, web |
| React, React DOM, React Router, Vite | MIT | web |
| `motion`, `lenis` | MIT | web |
| `gsap`, `@gsap/react` | GSAP Standard No Charge licence | web |
| IBM Plex Sans / Mono, Noto Sans Sinhala / Tamil | SIL OFL 1.1 | both; licence files in `shared/fonts/` |
| Amãna wordmark bitmaps | Trademark of Amãna Bank PLC | shown only to present the concept; see NOTICE.md |
| Rosette artwork and app icon | Original work, © 2026 novusian | both |

Resolved versions are in each app's lockfile; `apps/*/README.md` lists the full dependency set.
