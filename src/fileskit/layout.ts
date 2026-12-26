/** Frames a sheet takes to slide in. Each clip is this much longer than its scene. */
export const SLIDE = 42;

/** First frame of each scene, which is also where its sheet starts to slide in. */
export const START = { views: 256, find: 742, work: 1048, toolbar: 1486, end: 1828 } as const;

export const DURATION_IN_FRAMES = 2058;
