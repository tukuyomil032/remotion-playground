import { GlassGroup, GlassSurface } from "@glass-hq/liquid-glass/react";
import type { FC, ReactNode } from "react";
import { AbsoluteFill, OffthreadVideo, Sequence, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { ease, mix, swiftInOut } from "../snapzy/motion";
import { FONT_DISPLAY, FONT_MONO } from "../snapzy/theme";
import { END_GLASS_FROM, EndCard } from "./EndCard";
import { GlassFrame, useClipDrawn } from "./GlassFrame";
import { Intro } from "./Intro";
import { HEIGHT, WIDTH, WIPE } from "./layout";

// The film a kit gets: title, scenes of its real controls and an end card. A
// pane of glass wipes between them.

const PANE = 440;

export type SceneSpec = {
  /** The clip's file name in the kit's folder. */
  name: string;
  /** First frame of the scene, which is also where its wipe starts. */
  start: number;
  frames: number;
  titles: ReactNode;
  /** How far the camera has moved in by the end of the scene, and towards where. */
  camera?: { zoom: number; origin: string };
};

export type KitSpec = {
  name: string;
  tagline: string;
  /** Folder in public/ that holds the clips. */
  folder: string;
  scenes: readonly SceneSpec[];
  /** First frame of the end card. */
  end: number;
  durationInFrames: number;
  /** What the capsule on the end card says. */
  link: string;
};

/** Where the pane's middle is, `f` frames into a wipe. */
const paneX = (f: number): number => mix(-PANE, WIDTH + PANE, ease(f, 0, WIPE));

/** Shows a scene up to the leading edge of the pane, so the pane already holds the next scene. */
const Wiped: FC<{ children: ReactNode }> = ({ children }) => {
  const f = useCurrentFrame();
  const edge = Math.min(WIDTH, Math.max(0, paneX(f) + PANE / 2));
  return <AbsoluteFill style={{ clipPath: f >= WIPE ? undefined : `inset(0 ${WIDTH - edge}px 0 0)` }}>{children}</AbsoluteFill>;
};

const Clip: FC<{ src: string; frames: number; camera?: SceneSpec["camera"] }> = ({ src, frames, camera = { zoom: 1.06, origin: "50% 50%" } }) => {
  const f = useCurrentFrame();
  const drawn = useClipDrawn();
  return (
    <OffthreadVideo
      muted
      src={staticFile(src)}
      onVideoFrame={drawn}
      style={{ width: WIDTH, height: HEIGHT, transform: `scale(${mix(1, camera.zoom, f / frames)})`, transformOrigin: camera.origin }}
    />
  );
};

export const Title: FC<{ text: string; type?: string; from: number; to: number; y?: number }> = ({ text, type, from, to, y = 120 }) => {
  const f = useCurrentFrame();
  const { fps } = useVideoConfig();
  const show = swiftInOut(f, fps, from, to, { response: 0.55, dampingFraction: 1 });
  if (show < 0.003) {
    return null;
  }
  return (
    <div
      style={{
        position: "absolute",
        left: 0,
        right: 0,
        top: y,
        textAlign: "center",
        color: "white",
        opacity: show,
        filter: show < 0.99 ? `blur(${(1 - show) * 14}px)` : undefined,
        transform: `translateY(${(1 - show) * 28}px)`,
      }}
    >
      <div style={{ fontFamily: FONT_DISPLAY, fontSize: 108, fontWeight: 700, letterSpacing: -3, lineHeight: 1.05 }}>{text}</div>
      {type === undefined ? null : <div style={{ fontFamily: FONT_MONO, fontSize: 32, fontWeight: 500, marginTop: 24, opacity: 0.8 }}>{type}</div>}
    </div>
  );
};

export const KitFilm: FC<{ kit: KitSpec }> = ({ kit }) => {
  const frame = useCurrentFrame();
  const first = kit.scenes[0].start;
  const wipe = [...kit.scenes.map((s) => s.start), kit.end].find((start) => frame >= start && frame < start + WIPE);
  const clips = kit.scenes.filter((s) => frame >= s.start && frame < s.start + s.frames).length;
  const pane = wipe === undefined ? undefined : paneX(frame - wipe);
  // Off the page the glass is not drawn again and its last picture would stay.
  const showsPane = pane !== undefined && pane > -PANE / 2 && pane < WIDTH + PANE / 2;
  // Waiting for glass on a page without any would never end.
  const hasGlass = showsPane || frame < first + WIPE || frame >= kit.end + END_GLASS_FROM;

  return (
    <GlassFrame active={hasGlass} clips={clips}>
      <AbsoluteFill style={{ backgroundColor: "#1a1a80", overflow: "hidden" }}>
        <Sequence durationInFrames={first + WIPE}>
          <Intro name={kit.name} tagline={kit.tagline} />
        </Sequence>
        {kit.scenes.map((s) => (
          <Sequence key={s.name} from={s.start} durationInFrames={s.frames}>
            <Wiped>
              <Clip src={`${kit.folder}/${s.name}.mp4`} frames={s.frames} camera={s.camera} />
              {s.titles}
            </Wiped>
          </Sequence>
        ))}
        <Sequence from={kit.end} durationInFrames={kit.durationInFrames - kit.end}>
          <Wiped>
            <EndCard name={kit.name} link={kit.link} />
          </Wiped>
        </Sequence>
        {!showsPane ? null : (
          <GlassGroup material="clear" appearance="light" style={{ position: "absolute", inset: 0 }}>
            <GlassSurface
              radius="capsule"
              style={{ position: "absolute", left: pane - PANE / 2, top: -240, width: PANE, height: HEIGHT + 480 }}
            />
          </GlassGroup>
        )}
      </AbsoluteFill>
    </GlassFrame>
  );
};
