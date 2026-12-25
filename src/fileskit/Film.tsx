import type { FC } from "react";
import { type KitSpec, KitFilm, Title } from "../glasskit/KitFilm";
import { DURATION_IN_FRAMES, START } from "./layout";

// Clips of the real Files view filmed by scripts/fileskit.

// Moves in on the window from its top edge, so it never reaches the title.
const CAMERA = { zoom: 1.16, origin: "50% 21.7%" };

const KIT: KitSpec = {
  name: "FilesKit",
  tagline: "A complete file browser for SwiftUI",
  folder: "fileskit",
  // The repository's address goes here once it is public.
  link: "Built with GlassKit",
  end: START.end,
  durationInFrames: DURATION_IN_FRAMES,
  scenes: [
    { name: "views", start: START.views, frames: 528, camera: CAMERA, titles: <Title text="Four ways to look." from={24} to={9999} y={76} /> },
    { name: "find", start: START.find, frames: 348, camera: CAMERA, titles: <Title text="Sorted. Then found." from={24} to={9999} y={76} /> },
    { name: "work", start: START.work, frames: 480, titles: <Title text="Zip it. Trash it. Undo it." from={24} to={9999} y={76} /> },
    { name: "toolbar", start: START.toolbar, frames: 384, camera: CAMERA, titles: <Title text="A toolbar people make theirs." from={24} to={9999} y={76} /> },
  ],
};

export const Film: FC = () => <KitFilm kit={KIT} />;
