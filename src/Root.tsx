import type { FC } from "react";
import { Composition } from "remotion";
import { Film as FilesKitFilm } from "./fileskit/Film";
import * as FILESKIT from "./fileskit/layout";
import { Film as GlassKitFilm } from "./glasskit/Film";
import * as GLASSKIT from "./glasskit/layout";
import { Promo as MCVectorPromo } from "./mc-vector/Promo";
import { DURATION_IN_FRAMES, FPS, HEIGHT, WIDTH } from "./mc-vector/timeline";
import * as SNAPZY from "./snapzy/layout";
import { SnapzyPromo } from "./snapzy/Promo";

export const RemotionRoot: FC = () => {
  return (
    <>
      <Composition
        id="MCVectorPromo"
        component={MCVectorPromo}
        durationInFrames={DURATION_IN_FRAMES}
        fps={FPS}
        width={WIDTH}
        height={HEIGHT}
      />
      <Composition
        id="SnapzyPromo"
        component={SnapzyPromo}
        durationInFrames={SNAPZY.DURATION_IN_FRAMES}
        fps={SNAPZY.FPS}
        width={SNAPZY.WIDTH}
        height={SNAPZY.HEIGHT}
      />
      <Composition
        id="GlassKitPromo"
        component={GlassKitFilm}
        durationInFrames={GLASSKIT.DURATION_IN_FRAMES}
        fps={GLASSKIT.FPS}
        width={GLASSKIT.WIDTH}
        height={GLASSKIT.HEIGHT}
      />
      <Composition
        id="FilesKitPromo"
        component={FilesKitFilm}
        durationInFrames={FILESKIT.DURATION_IN_FRAMES}
        fps={GLASSKIT.FPS}
        width={GLASSKIT.WIDTH}
        height={GLASSKIT.HEIGHT}
      />
    </>
  );
};
