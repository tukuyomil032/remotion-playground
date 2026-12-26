import type { FC } from "react";
import { AbsoluteFill, useCurrentFrame, useVideoConfig } from "remotion";
import { swift } from "../snapzy/motion";
import { INK, Paper, rise, words } from "./Paper";

export const Ending: FC<{ name: string; link: string }> = ({ name, link }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const at = (delay: number) => rise(swift(frame, fps, { response: 0.6, dampingFraction: 1 }, delay));

  return (
    <AbsoluteFill>
      <Paper />
      <div style={{ ...words, top: 270, fontSize: 240, fontWeight: 700, letterSpacing: -7, lineHeight: "280px", ...at(26) }}>{name}</div>
      <div style={{ ...words, top: 590, ...at(40) }}>
        <span
          style={{
            display: "inline-block",
            padding: "0 52px",
            borderRadius: 50,
            backgroundColor: INK,
            color: "white",
            fontSize: 44,
            fontWeight: 600,
            letterSpacing: -0.4,
            lineHeight: "100px",
          }}
        >
          {link}
        </span>
      </div>
      <div style={{ ...words, top: 750, fontSize: 36, fontWeight: 500, lineHeight: "50px", ...at(54) }}>
        <span style={{ opacity: 0.7 }}>Swift Package · macOS 15+ · MIT</span>
      </div>
    </AbsoluteFill>
  );
};
