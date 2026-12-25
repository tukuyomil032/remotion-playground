export const FPS = 60;
export const WIDTH = 1920;
export const HEIGHT = 1080;

/** Frames a pane of glass takes to sweep one scene away and the next one in. */
export const WIPE = 44;

/** First frame of each scene, which is also where its wipe starts. */
export const START = { bar: 256, tear: 850, crumbs: 1082, parts: 1326, end: 1570 } as const;

export const DURATION_IN_FRAMES = 1800;
