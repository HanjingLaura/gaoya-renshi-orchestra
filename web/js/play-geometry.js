// Design units are independent of browser zoom, device pixel ratio and the
// CSS transform on the stage. Visuals and pointer hit-tests share these rails.
export const W = 1280;
export const H = 720;
export const FAR_Y = 194;
export const LINE_Y = 586;
export const APPROACH = 2.12;
export const KEYS = ['D', 'F', 'J', 'K'];
const FAR_WIDTH = 216;
const LINE_WIDTH = 920;

export function clamp(v, min = 0, max = 1) {
  return Math.min(max, Math.max(min, v));
}

export function widthAt(y) {
  return FAR_WIDTH + (y - FAR_Y) / (LINE_Y - FAR_Y) * (LINE_WIDTH - FAR_WIDTH);
}

// Rail indices are lane boundaries. Lane 0's receptor is at rail 0.5.
export function rail(index, y) {
  return W / 2 + (index / 4 - 0.5) * widthAt(y);
}

export function projectY(remaining, approach) {
  const t = 1 - remaining / approach;
  if (t >= 1) return LINE_Y + Math.min(62, 460 * (t - 1));
  return FAR_Y + (LINE_Y - FAR_Y) * t / (2.2 - 1.2 * t);
}

export function hitLane(canvas, clientX, clientY) {
  const r = canvas.getBoundingClientRect();
  if (!r.width || !r.height) return -1;
  const portrait = canvas.closest?.('.rotated');
  const x = portrait ? (clientY - r.top) * W / r.height : (clientX - r.left) * W / r.width;
  const y = portrait ? (r.right - clientX) * H / r.width : (clientY - r.top) * H / r.height;
  if (y < FAR_Y - 10 || y > H || x < 0 || x > W) return -1;
  const w = widthAt(clamp(y, FAR_Y, LINE_Y + 68));
  const u = (x - W / 2) / w + 0.5;
  // Large thumb-friendly hit zones below the line extend to both edges.
  if (y < LINE_Y - 44 && (u < -0.055 || u > 1.055)) return -1;
  return clamp(Math.floor(u * 4), 0, 3);
}
