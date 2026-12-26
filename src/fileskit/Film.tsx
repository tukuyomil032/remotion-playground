import type { FC, ReactNode } from "react";
import { AbsoluteFill, OffthreadVideo, Sequence, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { HEIGHT, WIDTH } from "../glasskit/layout";
import { ease, mix, swift } from "../snapzy/motion";
import { Ending } from "./Ending";
import { DURATION_IN_FRAMES, SLIDE, START } from "./layout";
import { Opening } from "./Opening";
import { rise, words } from "./Paper";

// Clips of the real Files view filmed by scripts/fileskit, on sheets of paper:
// each scene slides in over the one before it.

type Scene = {
  /** The clip's file name in public/fileskit. */
  name: string;
  start: number;
  /** Start of the next scene. */
  next: number;
  title: string;
  /** How far the camera has moved in by the end of the scene. */
  zoom: number;
};

// The camera moves in from the window's top edge, so it never reaches the title.
const ORIGIN = "50% 21.7%";

const SCENES: readonly Scene[] = [
  { name: "views", start: START.views, next: START.find, title: "Four ways to look.", zoom: 1.16 },
  { name: "find", start: START.find, next: START.work, title: "Sorted. Then found.", zoom: 1.16 },
  { name: "work", start: START.work, next: START.toolbar, title: "Zip it. Trash it. Undo it.", zoom: 1.06 },
  { name: "toolbar", start: START.toolbar, next: START.end, title: "A toolbar people make theirs.", zoom: 1.16 },
];

/** One sheet. It slides in from the right, and moves aside when the next one comes at `leaves`. */
const Sheet: FC<{ first?: boolean; leaves?: number; children: ReactNode }> = ({ first = false, leaves, children }) => {
  const f = useCurrentFrame();
  const enter = first ? 1 : ease(f, 0, SLIDE);
  const leave = leaves === undefined ? 0 : ease(f, leaves, leaves + SLIDE);
  return (
    <AbsoluteFill
      style={{
        overflow: "hidden",
        transform: `translateX(${(1 - enter) * WIDTH - leave * WIDTH * 0.24}px)`,
        boxShadow: enter > 0 && enter < 1 ? "0 0 90px rgba(40,34,24,0.42)" : undefined,
      }}
    >
      {children}
      {leave === 0 ? null : <AbsoluteFill style={{ backgroundColor: `rgba(40,34,24,${leave * 0.2})` }} />}
    </AbsoluteFill>
  );
};

const SceneSheet: FC<{ scene: Scene }> = ({ scene }) => {
  const f = useCurrentFrame();
  const { fps } = useVideoConfig();
  const frames = scene.next + SLIDE - scene.start;
  return (
    <Sheet leaves={scene.next - scene.start}>
      <OffthreadVideo
        muted
        src={staticFile(`fileskit/${scene.name}.mp4`)}
        style={{ width: WIDTH, height: HEIGHT, transform: `scale(${mix(1, scene.zoom, f / frames)})`, transformOrigin: ORIGIN }}
      />
      <div
        style={{
          ...words,
          top: 76,
          fontSize: 108,
          fontWeight: 700,
          letterSpacing: -3,
          lineHeight: 1.05,
          ...rise(swift(f, fps, { response: 0.55, dampingFraction: 1 }, 24)),
        }}
      >
        {scene.title}
      </div>
    </Sheet>
  );
};

export const Film: FC = () => (
  <AbsoluteFill style={{ overflow: "hidden" }}>
    <Sequence durationInFrames={START.views + SLIDE}>
      <Sheet first leaves={START.views}>
        <Opening name="FilesKit" tagline="A complete file browser for SwiftUI" />
      </Sheet>
    </Sequence>
    {SCENES.map((scene) => (
      <Sequence key={scene.name} from={scene.start} durationInFrames={scene.next + SLIDE - scene.start}>
        <SceneSheet scene={scene} />
      </Sequence>
    ))}
    <Sequence from={START.end} durationInFrames={DURATION_IN_FRAMES - START.end}>
      <Sheet>
        <Ending name="FilesKit" link="github.com/tukuyomil032/FilesKit" />
      </Sheet>
    </Sequence>
  </AbsoluteFill>
);
