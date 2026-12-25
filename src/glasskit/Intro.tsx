import { GlassGroup, GlassSurface } from "@glass-hq/liquid-glass/react";
import type { FC } from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { ease, mix, swift } from "../snapzy/motion";
import { FONT_DISPLAY } from "../snapzy/theme";
import { WIDTH } from "./layout";

// A drop of clear glass crosses the name and bends it, then falls below and
// stretches into the tagline's capsule. Two droplets trail behind and melt in.
//
// This glass is the web library @glass-hq/liquid-glass. It is only used for
// titles and transitions: every GlassKit control in the film is the real one.

const NAME = [..."GlassKit"];
const NAME_Y = 470;
const TAGLINE_Y = 742;
const DROP = 340;

const CROSS = [22, 160] as const;
const SETTLE = 160;

/**
 * Center and size of a drop that runs `lag` frames behind the first one. The
 * droplets settle without overshoot, or they would poke out of the capsule.
 */
const dropAt = (frame: number, fps: number, size: number, lag: number) => {
  const f = frame - lag;
  const grow = swift(f, fps, { response: 0.6, dampingFraction: 0.72 }, 6);
  const cross = ease(f, CROSS[0], CROSS[1]);
  const fall = swift(f, fps, { response: 0.62, dampingFraction: lag > 0 ? 1 : 0.76 }, SETTLE);
  return {
    x: mix(mix(150, 1640, cross), WIDTH / 2, fall),
    y: mix(NAME_Y + 60 * Math.sin(cross * Math.PI * 2), TAGLINE_Y, fall),
    size: size * grow,
    fall,
  };
};

const Drop: FC<{ x: number; y: number; width: number; height: number }> = ({ x, y, width, height }) =>
  width < 2 ? null : (
    <GlassSurface
      radius="capsule"
      style={{ position: "absolute", left: x - width / 2, top: y - height / 2, width, height }}
    />
  );

export const Intro: FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const main = dropAt(frame, fps, DROP, 0);
  const second = dropAt(frame, fps, 104, 12);
  const third = dropAt(frame, fps, 66, 21);
  const words = ease(frame, SETTLE + 14, SETTLE + 44);
  const push = mix(1.12, 1, ease(frame, -60, 300));

  return (
    <AbsoluteFill style={{ backgroundColor: "#1a1a80", overflow: "hidden" }}>
      <Img
        src={staticFile("glasskit/backdrop.png")}
        style={{ position: "absolute", width: "100%", height: "100%", transform: `scale(${push})` }}
      />
      <div
        style={{
          position: "absolute",
          left: 0,
          right: 0,
          top: NAME_Y - 190,
          display: "flex",
          justifyContent: "center",
          color: "white",
          fontFamily: FONT_DISPLAY,
          fontSize: 330,
          fontWeight: 700,
          letterSpacing: -10,
          lineHeight: "380px",
        }}
      >
        {NAME.map((letter, i) => {
          const show = swift(frame, fps, { response: 0.7, dampingFraction: 0.9 }, 4 + i * 2.6);
          const blur = (1 - Math.min(show, 1)) * 24;
          return (
            <span
              key={i}
              style={{
                opacity: Math.min(show, 1),
                filter: blur > 0.3 ? `blur(${blur}px)` : undefined,
                transform: `translateY(${(1 - show) * 60}px)`,
              }}
            >
              {letter}
            </span>
          );
        })}
      </div>
      <GlassGroup material="clear" appearance="light" spacing={46} style={{ position: "absolute", inset: 0 }}>
        <Drop x={third.x} y={third.y} width={third.size} height={third.size} />
        <Drop x={second.x} y={second.y} width={second.size} height={second.size} />
        <Drop
          x={main.x}
          y={main.y}
          width={mix(main.size, 960, main.fall)}
          height={mix(main.size, 122, main.fall)}
        />
      </GlassGroup>
      <div
        style={{
          position: "absolute",
          left: 0,
          right: 0,
          top: TAGLINE_Y - 40,
          lineHeight: "80px",
          textAlign: "center",
          color: "white",
          fontFamily: FONT_DISPLAY,
          fontSize: 48,
          fontWeight: 600,
          letterSpacing: -0.6,
          opacity: words,
          filter: words < 0.99 ? `blur(${(1 - words) * 12}px)` : undefined,
        }}
      >
        Liquid Glass controls for SwiftUI
      </div>
    </AbsoluteFill>
  );
};
