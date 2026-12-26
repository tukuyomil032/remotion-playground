import type { CSSProperties, FC } from "react";
import { AbsoluteFill } from "remotion";
import { FONT_DISPLAY } from "../snapzy/theme";

/** Near black, for the words on the paper. */
export const INK = "#1c1c1e";

export const words: CSSProperties = {
  position: "absolute",
  left: 0,
  right: 0,
  textAlign: "center",
  color: INK,
  fontFamily: FONT_DISPLAY,
};

/** `show` goes from 0 to 1: the words rise into focus. */
export const rise = (show: number): CSSProperties => {
  const t = Math.min(1, Math.max(0, show));
  return {
    opacity: t,
    filter: t < 0.99 ? `blur(${(1 - t) * 14}px)` : undefined,
    transform: `translateY(${(1 - t) * 28}px)`,
  };
};

// The same sheet as Paper in scripts/fileskit/stage/FilmStage.swift, where it is
// filmed behind the window. The angle is the diagonal of a 16:9 frame.
export const Paper: FC = () => (
  <AbsoluteFill
    style={{
      backgroundColor: "rgb(231, 228, 221)",
      backgroundImage:
        "linear-gradient(119.36deg, rgba(255,255,255,0.75) 0%, rgba(255,255,255,0.1) 50%, rgba(128,117,102,0.28) 100%)",
    }}
  />
);
