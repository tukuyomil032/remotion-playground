import type { FC } from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { ease, mix, swift } from "../snapzy/motion";
import { WIDTH } from "../glasskit/layout";
import { Paper, rise, words } from "./Paper";

// A folder opens, three pictures come up out of it, and the name appears below.

const FOLDER = { width: 380, height: 270, top: 200 } as const;

const PHOTOS = [
  { file: "aurora", x: -104, up: 96, turn: -11, delay: 30 },
  { file: "sunrise", x: 104, up: 100, turn: 10, delay: 36 },
  { file: "coast", x: 0, up: 140, turn: -1, delay: 42 },
] as const;

export const Opening: FC<{ name: string; tagline: string }> = ({ name, tagline }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const appear = swift(frame, fps, { response: 0.6, dampingFraction: 0.82 }, 4);
  const open = swift(frame, fps, { response: 0.7, dampingFraction: 0.8 }, 26);
  const push = mix(1, 1.05, ease(frame, 0, 420));

  return (
    <AbsoluteFill style={{ overflow: "hidden" }}>
      <Paper />
      <AbsoluteFill style={{ transform: `scale(${push})` }}>
        <div
          style={{
            position: "absolute",
            left: (WIDTH - FOLDER.width) / 2,
            top: FOLDER.top,
            width: FOLDER.width,
            height: FOLDER.height,
            opacity: Math.min(1, appear * 1.4),
            transform: `translateY(${(1 - appear) * 60}px) scale(${mix(0.8, 1, appear)})`,
            filter: "drop-shadow(0 26px 34px rgba(60,50,36,0.28))",
          }}
        >
          <svg width={FOLDER.width} height={FOLDER.height} style={{ position: "absolute", overflow: "visible" }} aria-hidden>
            <title>Folder</title>
            <path d="M0 26 Q0 0 26 0 H128 Q142 0 151 10 L170 30 H354 Q380 30 380 56 V244 Q380 270 354 270 H26 Q0 270 0 244 Z" fill="#2f5c84" />
          </svg>
          {PHOTOS.map((p) => {
            const up = swift(frame, fps, { response: 0.75, dampingFraction: 0.74 }, p.delay);
            return (
              <Img
                key={p.file}
                src={staticFile(`fileskit/photos/${p.file}.png`)}
                style={{
                  position: "absolute",
                  left: FOLDER.width / 2 - 105,
                  top: 62,
                  width: 210,
                  height: 140,
                  objectFit: "cover",
                  borderRadius: 14,
                  border: "5px solid white",
                  boxSizing: "border-box",
                  boxShadow: "0 8px 18px rgba(20,20,30,0.3)",
                  transform: `translate(${p.x * up}px, ${-p.up * up}px) rotate(${p.turn * up}deg)`,
                }}
              />
            );
          })}
          <div
            style={{
              position: "absolute",
              left: 0,
              top: 74,
              width: FOLDER.width,
              height: FOLDER.height - 74,
              borderRadius: 26,
              background: "linear-gradient(180deg, #6fa5d0 0%, #447cab 100%)",
              boxShadow: "inset 0 2px 0 rgba(255,255,255,0.35)",
              transformOrigin: "50% 100%",
              transform: `perspective(900px) rotateX(${-24 * open}deg)`,
            }}
          />
        </div>
        <div style={{ ...words, top: 520, display: "flex", justifyContent: "center", fontSize: 250, fontWeight: 700, letterSpacing: -8, lineHeight: "290px" }}>
          {[...name].map((letter, i) => (
            <span key={i} style={rise(swift(frame, fps, { response: 0.7, dampingFraction: 1 }, 54 + i * 2.6))}>
              {letter}
            </span>
          ))}
        </div>
        <div style={{ ...words, top: 830, fontSize: 52, fontWeight: 500, letterSpacing: -0.8, lineHeight: "80px", ...rise(ease(frame, 100, 132) * 1) }}>
          <span style={{ opacity: 0.72 }}>{tagline}</span>
        </div>
      </AbsoluteFill>
    </AbsoluteFill>
  );
};
