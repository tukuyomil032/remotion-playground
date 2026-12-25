import type { FC } from "react";
import { type KitSpec, KitFilm, Title } from "./KitFilm";
import { DURATION_IN_FRAMES, START } from "./layout";

// Clips of real GlassKit controls filmed by scripts/glasskit.

const KIT: KitSpec = {
  name: "GlassKit",
  tagline: "Liquid Glass controls for SwiftUI",
  folder: "glasskit",
  link: "github.com/tukuyomil032/GlassKit",
  end: START.end,
  durationInFrames: DURATION_IN_FRAMES,
  scenes: [
    {
      name: "bar",
      start: START.bar,
      frames: 636,
      titles: (
        <>
          <Title text="Press it. Pull it." type="GlassLiquidBar" from={30} to={286} y={210} />
          <Title text="One bar. Every screen." type="GlassLiquidBar" from={304} to={9999} y={210} />
        </>
      ),
    },
    {
      name: "tear",
      start: START.tear,
      frames: 276,
      titles: <Title text="Tears off. Melts back." type="GlassTearOff" from={24} to={9999} y={210} />,
    },
    {
      name: "crumbs",
      start: START.crumbs,
      frames: 288,
      titles: <Title text="Follow the path." type="GlassBreadcrumbBar  ·  glassDropDent" from={24} to={9999} y={96} />,
    },
    {
      name: "parts",
      start: START.parts,
      frames: 288,
      titles: <Title text="And the rest of the kit." type="GlassSegmentedPicker  ·  GlassSearchField  ·  rollingNumber" from={24} to={9999} y={96} />,
    },
  ],
};

export const Film: FC = () => <KitFilm kit={KIT} />;
