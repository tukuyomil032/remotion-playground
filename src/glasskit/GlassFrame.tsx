import { glassDrawn, refreshGlass } from "@glass-hq/liquid-glass";
import type { FC, ReactNode } from "react";
import { createContext, useCallback, useContext, useLayoutEffect, useRef } from "react";
import { useCurrentFrame, useDelayRender, useRemotionEnvironment } from "remotion";

const ClipDrawn = createContext<() => void>(() => undefined);

/** A film clip calls this when its picture for the current frame is on the page. */
export const useClipDrawn = (): (() => void) => useContext(ClipDrawn);

// The glass is drawn by WebGL after the page changes, so every frame of the
// video waits until all glass shows the page as it is in that frame. Clips load
// their picture later still: the glass is drawn after `clips` of them arrived.
export const GlassFrame: FC<{ active: boolean; clips: number; children: ReactNode }> = ({ active, clips, children }) => {
  const frame = useCurrentFrame();
  const { isRendering } = useRemotionEnvironment();
  const { delayRender, continueRender, cancelRender } = useDelayRender();
  const missing = useRef(0);
  const draw = useRef<() => void>(() => undefined);

  const clipDrawn = useCallback(() => {
    missing.current -= 1;
    if (missing.current === 0) {
      draw.current();
    }
  }, []);

  useLayoutEffect(() => {
    if (!active) {
      missing.current = 0;
      draw.current = () => undefined;
      return;
    }
    const handle = delayRender(`Glass of frame ${frame}`);
    draw.current = () => {
      refreshGlass();
      glassDrawn().then(() => continueRender(handle), cancelRender);
    };
    missing.current = isRendering ? clips : 0;
    if (missing.current === 0) {
      draw.current();
    }
    return () => continueRender(handle);
  }, [active, clips, frame, isRendering, delayRender, continueRender, cancelRender]);

  return <ClipDrawn.Provider value={clipDrawn}>{children}</ClipDrawn.Provider>;
};
