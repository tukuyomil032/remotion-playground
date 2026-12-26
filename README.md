# Remotion Playground

Code-built promo videos made with Remotion. The MC-Vector and Snapzy videos are drawn in code in every frame, and their music and sound effects are synthesized by scripts. The GlassKit and FilesKit videos film the real controls and are silent.

| Video | Composition | Sources |
|---|---|---|
| MC-Vector promo | `MCVectorPromo` | `src/mc-vector/`, `scripts/mc-vector/`, `docs/mc-vector/` |
| Snapzy demo (fan-made) | `SnapzyPromo` | `src/snapzy/`, `scripts/snapzy/`, `docs/snapzy/` |
| GlassKit promo | `GlassKitPromo` | `src/glasskit/`, `scripts/glasskit/`, `public/glasskit/` |
| FilesKit promo | `FilesKitPromo` | `src/fileskit/`, `scripts/fileskit/`, `public/fileskit/` |

Shared pieces live in `src/shared/` (the warp timing that plays a scene at varying speeds) and `scripts/shared/dsp.ts` (filters, reverb, instruments, WAV output, loudness).

## Set up

~~~sh
bun install
bun run generate:audio:mc-vector   # writes public/mc-vector/audio/*.wav (not committed)
bun run generate:audio:snapzy      # writes public/snapzy/audio/*.wav (not committed)
bun run dev                        # Remotion Studio
~~~

The audio scripts need `ffmpeg` at `/opt/homebrew/bin/ffmpeg`.

## Output preview
<details>
    <summary>
    MC-Vector
    </summary>
<video src="https://github.com/user-attachments/assets/7f76ccb6-ebba-48a3-b9f3-3163c6cfa1a4" controls width="600"></video>
</details>
<details>
    <summary>
    Snapzy
    </summary>
<video src="https://github.com/user-attachments/assets/93756672-e91c-4901-ba1d-d66ed2409fc8" controls width="600"></video>
</details>

## Scripts

- `bun run dev`: open Remotion Studio.
- `bun run render:mc-vector`: render `out/mc-vector-promo.mp4`.
- `bun run render:snapzy`: render `out/snapzy-promo.mp4`.
- `bun run film:glasskit [scene ...]`: film the GlassKit controls again into `public/glasskit/`.
- `bun run render:glasskit`: render `out/glasskit-promo.mp4`, fitted into 10 MB.
- `bun run film:fileskit [scene ...]`: film the FilesKit scenes again into `public/fileskit/`. Run `scripts/fileskit/build.sh` first.
- `bun run render:fileskit`: render `out/fileskit-promo.mp4`, fitted into 10 MB.
- `bun run generate:audio:mc-vector` / `generate:audio:snapzy`: synthesize each video's BGM and sound effects.
- `bun run build`: bundle the project.
- `bun run lint`: run oxlint and the TypeScript type check.

## MC-Vector

- `src/mc-vector/layout.ts`: where each scene sits on the timeline (shared by the video and the audio script).
- `src/mc-vector/timeline.ts`: the stage color and the sound cues.
- `src/mc-vector/speed/`, `security/`, `ops/`, `hook/`, `title/`: the scenes.
- `scripts/mc-vector/generate-audio.ts`: the soundtrack.
- `docs/mc-vector/facts.md`: verified facts about MC-Vector (features, design tokens, backend, claims to avoid).
- `docs/mc-vector/video-concept.md`: the video's structure and how it is built.

## Snapzy

A fan-made demo of [Snapzy](https://github.com/duongductrong/Snapzy), the open-source macOS screenshot app by duongductrong. Not affiliated with the Snapzy project.

- `src/snapzy/layout.ts`, `src/snapzy/timing.ts`: scene lengths, every click and capture, and the sound cues built from them.
- `src/snapzy/glass/Glass.tsx`: the Liquid Glass approximation (backdrop refraction, frost, rim light, sheen).
- `src/snapzy/motion.ts`: SwiftUI-style springs (`response` / `dampingFraction`).
- `src/snapzy/desktop/`, `content/`, `ui/`, `ui/editors/`: the Mac desktop, the made-up captured windows, and the Snapzy UI replicas.
- `src/snapzy/scenes/`: Open, Onboard, Capture, Ocr, Annotate, Video, History, Outro.
- `scripts/snapzy/generate-audio.ts`: the soundtrack.
- `docs/snapzy/facts.md`, `docs/snapzy/video-concept.md`: verified facts and the video's structure.

Notes:

- Text is set in SF Pro, which must be installed on the machine that renders (it is on macOS). The font is not included in this repository.
- `public/snapzy/icon.png` is Snapzy's app icon (from Snapzy, BSD-3-Clause, © duongductrong). The app's name and icon belong to its author.

## GlassKit

A 30-second silent promo for [GlassKit](https://github.com/tukuyomil032/GlassKit), Liquid Glass controls for SwiftUI.

- `scripts/glasskit/stage/`: a small Mac app that plays each scene with the real GlassKit controls and films its own window. It needs macOS 26, the screen recording permission, and the GlassKit checkout at `../Swift/GlassKit`.
- `scripts/glasskit/film.sh`: builds the app, films the scenes and writes `public/glasskit/*.mp4`.
- `scripts/glasskit/loop.sh <out.webp>`: films the bar over a still backdrop and makes the short loop for GlassKit's README. It also needs `img2webp` and `uv`.
- `src/glasskit/layout.ts`: where each scene starts. `Film.tsx` lists the scenes and titles, and `KitFilm.tsx` puts them together with the wipes; `Intro.tsx` and `EndCard.tsx` are the title and the end card.
- `src/glasskit/GlassFrame.tsx`: makes every frame wait until the web glass is drawn.

The glass in the title, the wipes and the end card is [`@glass-hq/liquid-glass`](https://www.npmjs.com/package/@glass-hq/liquid-glass) (MIT). Every control in the scenes is GlassKit's own.

## FilesKit

A 34-second silent promo for FilesKit, a file browser for SwiftUI, on sheets of paper that slide over each other. The scenes show the real Files view of MC-Vector, which FilesKit is made from, on a folder of drawn sample files.

- `scripts/fileskit/build.sh`: checks out MC-Vector at a fixed commit into its `native/.build/film/worktree`, adds the files in `stage/` and builds the stage app. It needs MC-Vector at `../JS/App/MC-Vector` (or `MC_VECTOR`), built once with `native/build.sh`, and an app from before the view moved to FilesKit for its icons and texts (`RESOURCES_APP`). Remove the checkout with `git worktree remove` when done.
- `scripts/fileskit/stage/`: plays each scene and films its own window, behind the windows in use and without taking the focus. Buttons are pressed by mouse events sent inside the app; menus, table rows, typing and toolbar drags are shown by the pointer while the code makes the change.
- `scripts/fileskit/film.sh`: films every scene `TAKES` times (3) at half speed, keeps the smoothest take and writes `public/fileskit/*.mp4`.
- `scripts/fileskit/demo.py`: draws the pictures and writes the sample files.
- `src/fileskit/`: where each scene starts, the titles, the opening, the paper and the ending. The opening uses three of the drawn pictures, copied to `public/fileskit/photos/`.
