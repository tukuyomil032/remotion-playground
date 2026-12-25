import { GlassGroup, GlassSurface } from "@glass-hq/liquid-glass/react";
import type { FC, ReactNode } from "react";
import { AbsoluteFill, OffthreadVideo, Sequence, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { ease, mix, swiftInOut } from "../snapzy/motion";
import { FONT_DISPLAY, FONT_MONO } from "../snapzy/theme";
import { END_GLASS_FROM, EndCard } from "./EndCard";
import { GlassFrame, useClipDrawn } from "./GlassFrame";
import { Intro } from "./Intro";
import { DURATION_IN_FRAMES, HEIGHT, START, WIDTH, WIPE } from "./layout";

// The film: title, four scenes of real GlassKit controls filmed by
// scripts/glasskit, and an end card. A pane of glass wipes between them.

const PANE = 440;

type SceneSpec = { name: string; start: number; frames: number };

const SCENES: readonly SceneSpec[] = [
  { name: "bar", start: START.bar, frames: 636 },
  { name: "tear", start: START.tear, frames: 276 },
  { name: "crumbs", start: START.crumbs, frames: 288 },
  { name: "parts", start: START.parts, frames: 288 },
];

/** Where the pane's middle is, `f` frames into a wipe. */
const paneX = (f: number): number => mix(-PANE, WIDTH + PANE, ease(f, 0, WIPE));

/** Shows a scene up to the leading edge of the pane, so the pane already holds the next scene. */
const Wiped: FC<{ children: ReactNode }> = ({ children }) => {
  const f = useCurrentFrame();
  const edge = Math.min(WIDTH, Math.max(0, paneX(f) + PANE / 2));
  return <AbsoluteFill style={{ clipPath: f >= WIPE ? undefined : `inset(0 ${WIDTH - edge}px 0 0)` }}>{children}</AbsoluteFill>;
};

const Clip: FC<{ name: string; frames: number }> = ({ name, frames }) => {
  const f = useCurrentFrame();
  const drawn = useClipDrawn();
  return (
    <OffthreadVideo
      muted
      src={staticFile(`glasskit/${name}.mp4`)}
      onVideoFrame={drawn}
      style={{ width: WIDTH, height: HEIGHT, transform: `scale(${mix(1, 1.06, f / frames)})` }}
    />
  );
};

const Title: FC<{ text: string; type: string; from: number; to: number; y?: number }> = ({ text, type, from, to, y = 120 }) => {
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
      <div style={{ fontFamily: FONT_MONO, fontSize: 32, fontWeight: 500, marginTop: 24, opacity: 0.8 }}>{type}</div>
    </div>
  );
};

/** Titles by scene; `from` and `to` count from the scene's first frame. */
const TITLES: Record<string, ReactNode> = {
  bar: (
    <>
      <Title text="Press it. Pull it." type="GlassLiquidBar" from={30} to={286} y={210} />
      <Title text="One bar. Every screen." type="GlassLiquidBar" from={304} to={9999} y={210} />
    </>
  ),
  tear: <Title text="Tears off. Melts back." type="GlassTearOff" from={24} to={9999} y={210} />,
  crumbs: <Title text="Follow the path." type="GlassBreadcrumbBar  ·  glassDropDent" from={24} to={9999} y={96} />,
  parts: <Title text="And the rest of the kit." type="GlassSegmentedPicker  ·  GlassSearchField  ·  rollingNumber" from={24} to={9999} y={96} />,
};

export const Film: FC = () => {
  const frame = useCurrentFrame();
  const wipe = Object.values(START).find((start) => frame >= start && frame < start + WIPE);
  const clips = SCENES.filter((s) => frame >= s.start && frame < s.start + s.frames).length;
  const pane = wipe === undefined ? undefined : paneX(frame - wipe);
  // Off the page the glass is not drawn again and its last picture would stay.
  const showsPane = pane !== undefined && pane > -PANE / 2 && pane < WIDTH + PANE / 2;
  // Waiting for glass on a page without any would never end.
  const hasGlass = showsPane || frame < START.bar + WIPE || frame >= START.end + END_GLASS_FROM;

  return (
    <GlassFrame active={hasGlass} clips={clips}>
      <AbsoluteFill style={{ backgroundColor: "#1a1a80", overflow: "hidden" }}>
        <Sequence durationInFrames={START.bar + WIPE}>
          <Intro />
        </Sequence>
        {SCENES.map((s) => (
          <Sequence key={s.name} from={s.start} durationInFrames={s.frames}>
            <Wiped>
              <Clip name={s.name} frames={s.frames} />
              {TITLES[s.name]}
            </Wiped>
          </Sequence>
        ))}
        <Sequence from={START.end} durationInFrames={DURATION_IN_FRAMES - START.end}>
          <Wiped>
            <EndCard />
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
