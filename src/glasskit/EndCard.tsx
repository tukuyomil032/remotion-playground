import { GlassGroup, GlassSurface } from "@glass-hq/liquid-glass/react";
import type { CSSProperties, FC } from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { mix, swift } from "../snapzy/motion";
import { FONT_DISPLAY } from "../snapzy/theme";
import { WIDTH } from "./layout";

const URL_Y = 640;
/** First frame of the card with glass on it. */
export const END_GLASS_FROM = 40;

const centered: CSSProperties = {
  position: "absolute",
  left: 0,
  right: 0,
  textAlign: "center",
  color: "white",
  fontFamily: FONT_DISPLAY,
};

export const EndCard: FC<{ name: string; link: string }> = ({ name, link }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const at = (delay: number, dampingFraction = 1) => Math.max(0, swift(frame, fps, { response: 0.6, dampingFraction }, delay));
  const appear = (delay: number): CSSProperties => {
    const show = Math.min(1, at(delay));
    return {
      opacity: show,
      filter: show < 0.99 ? `blur(${(1 - show) * 14}px)` : undefined,
      transform: `translateY(${(1 - show) * 28}px)`,
    };
  };
  const drop = 120 * at(END_GLASS_FROM - 2, 0.75);
  const width = mix(drop, 960, at(50, 0.78));

  return (
    <AbsoluteFill>
      <Img src={staticFile("glasskit/backdrop.png")} style={{ position: "absolute", width: "100%", height: "100%" }} />
      <div style={{ ...centered, top: 270, fontSize: 240, fontWeight: 700, letterSpacing: -7, lineHeight: "280px", ...appear(22) }}>{name}</div>
      {frame < END_GLASS_FROM ? null : (
        <GlassGroup material="clear" appearance="light" style={{ position: "absolute", inset: 0 }}>
          <GlassSurface
            radius="capsule"
            style={{ position: "absolute", left: (WIDTH - width) / 2, top: URL_Y - drop / 2, width, height: drop }}
          />
        </GlassGroup>
      )}
      <div style={{ ...centered, top: URL_Y - 40, fontSize: 46, fontWeight: 600, letterSpacing: -0.4, lineHeight: "80px", ...appear(62) }}>
        {link}
      </div>
      <div style={{ ...centered, top: 770, fontSize: 36, fontWeight: 500, lineHeight: "50px", ...appear(76) }}>
        <span style={{ opacity: 0.85 }}>Swift Package · macOS 15+ · MIT</span>
      </div>
    </AbsoluteFill>
  );
};
