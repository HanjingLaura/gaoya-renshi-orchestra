// Procedural crystal cuts and gold inlay are painted once at display resolution.
// The live renderer only scales, lights and layers the sprites on the rail plane.
import { W, H, FAR_Y, LINE_Y, rail } from './play-geometry.js';

export const TAU = Math.PI * 2;
export const GOLD = '#ffcf69';
export const ERROR = '#ff617d';
export const WHITE = '#fffdf1';
export const DRAW_FONT = '"Rajdhani", "Arial Narrow", Arial, sans-serif';
export const ZH_FONT = '"LXGW WenKai", "Microsoft YaHei", "PingFang SC", sans-serif';

export function colorsFor(theme) {
  switch (theme.id) {
    case 'theme_swan': return ['#6ceaff', '#bb94ff', '#fff4c1'];
    case 'theme_crimson': return ['#ffb560', '#ff537a', '#a5f4ff'];
    case 'theme_jade': return ['#68ffd5', '#9bb9ff', '#ffdf77'];
    default: return ['#45eaff', '#ff68c5', GOLD];
  }
}

export function rgba(hex, alpha) {
  const rgb = parseInt(hex.slice(1), 16);
  return `rgba(${rgb >> 16},${(rgb >> 8) & 255},${rgb & 255},${alpha})`;
}

export function gradient(ctx, x1, y1, x2, y2, stops) {
  const g = ctx.createLinearGradient(x1, y1, x2, y2);
  for (const [t, color] of stops) g.addColorStop(t, color);
  return g;
}

export function polygon(ctx, coords, fill, stroke = null, width = 1) {
  ctx.beginPath();
  ctx.moveTo(coords[0], coords[1]);
  for (let i = 2; i < coords.length; i += 2) ctx.lineTo(coords[i], coords[i + 1]);
  if (fill) {
    ctx.closePath();
    ctx.fillStyle = fill;
    ctx.fill();
  }
  if (stroke) {
    ctx.strokeStyle = stroke;
    ctx.lineWidth = width;
    ctx.stroke();
  }
}

export function diamond(ctx, x, y, rx, ry, fill, stroke, width) {
  polygon(ctx, [x, y - ry, x + rx, y, x, y + ry, x - rx, y], fill, stroke, width);
}

export function ellipse(ctx, x, y, rx, ry, fill, stroke, width = 1) {
  ctx.beginPath();
  ctx.ellipse(x, y, rx, ry, 0, 0, TAU);
  if (fill) {
    ctx.fillStyle = fill;
    ctx.fill();
  }
  if (stroke) {
    ctx.strokeStyle = stroke;
    ctx.lineWidth = width;
    ctx.stroke();
  }
}

export function surface(w, h, dpi, paint) {
  const canvas = document.createElement('canvas');
  canvas.width = Math.ceil(w * dpi);
  canvas.height = Math.ceil(h * dpi);
  const ctx = canvas.getContext('2d');
  ctx.scale(canvas.width / w, canvas.height / h);
  paint(ctx);
  return canvas;
}

export function light(color) {
  return surface(192, 192, 1, ctx => {
    const g = ctx.createRadialGradient(96, 96, 0, 96, 96, 96);
    for (const [t, a] of [[0, 1], [0.18, 0.72], [0.5, 0.25], [0.77, 0.05], [1, 0]]) {
      g.addColorStop(t, rgba(color, a));
    }
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, 192, 192);
  });
}

export function glow(ctx, texture, x, y, rx, ry, alpha = 1) {
  const previous = ctx.globalAlpha;
  ctx.globalAlpha *= alpha;
  ctx.drawImage(texture, x - rx, y - ry, rx * 2, ry * 2);
  ctx.globalAlpha = previous;
}

export function glint(ctx, x, y, r, color = WHITE, stretch = 1) {
  polygon(ctx, [
    x, y - r * stretch, x + r * 0.18, y - r * 0.18, x + r, y,
    x + r * 0.18, y + r * 0.18, x, y + r * stretch,
    x - r * 0.18, y + r * 0.18, x - r, y, x - r * 0.18, y - r * 0.18,
  ], color);
}

export function accentCrown(ctx, x, y, scale, sparkle) {
  ctx.save();
  ctx.translate(x, y);
  ctx.scale(scale, scale);
  ctx.shadowColor = '#ffa31a';
  ctx.shadowBlur = 10;
  ellipse(ctx, 0, 0, 52, 24, null, GOLD, 3);
  polygon(ctx, [-23,-23, -28,-42, -12,-33, 0,-51, 12,-33, 28,-42, 23,-23], GOLD, WHITE, 2);
  glint(ctx, 0, -1, 20 + sparkle * 3, '#9a4800');
  glint(ctx, 0, -1, 16 + sparkle * 3, '#fff8be');
  glint(ctx, 0, -1, 10, WHITE);
  ctx.restore();
}

function noteGlyph(color, halo, notation, dpi) {
  return surface(248, 216, dpi, ctx => {
    ctx.translate(124, 160);
    const isWhole = notation === 'whole';
    const isHollow = isWhole || notation === 'half' || notation === 'dotted_half';
    const hasStem = !isWhole;
    const flagCount = notation === 'sixteenth' ? 2 : (notation === 'eighth' || notation === 'dotted_eighth') ? 1 : 0;
    const hasDot = notation.startsWith('dotted_');

    // 1. Floor halo & ambient aura anchored strictly to notehead center (y=0).
    glow(ctx, halo, 0, 2, 122, 42, 0.64);
    glow(ctx, halo, 0, hasStem ? -46 : 0, 86, hasStem ? 76 : 48, 0.36);

    // 2. Sculpted 3D chamfered crystal prism deck combining punchy arcade crystal readability + musical notehead.
    const back = gradient(ctx, 0, -14, 0, 20, [
      [0, '#fff'], [0.16, color], [0.58, '#364498'], [1, '#0e1338'],
    ]);
    const face = gradient(ctx, 0, -13, 0, 10, [
      [0, '#fff'], [0.32, color], [0.76, color], [1, '#fff8eb'],
    ]);
    polygon(ctx, [-86,2, -72,-12, 72,-12, 86,2, 78,12, 68,18, -68,18, -78,12], back, color, 2.0);
    polygon(ctx, [-85,-1, -72,-13, 72,-13, 85,-1, 71,9, -71,9], face, '#fffef4', 2.2);
    polygon(ctx, [-68,12, 68,12, 61,15.5, -61,15.5], '#fbfffd');
    for (const side of [-1, 1]) {
      ctx.save();
      ctx.scale(side, 1);
      polygon(ctx, [16,-11, 60,-11, 34,3], '#ffffff70');
      polygon(ctx, [70,-11, 40,7, 58,7], '#142b744d');
      polygon(ctx, [72,-10, 82,-1, 71,6, 61,6], '#fff9');
      polygon(ctx, [24,-1, 66,-1], null, '#fffe', 1.8);
      diamond(ctx, 86, -1, 8.2, 6.8, color, '#fff', 1.5);
      diamond(ctx, 86, -1, 3.8, 3.0, '#fff');
      ctx.restore();
    }
    polygon(ctx, [-100,-1, 100,-1], null, rgba(color, 0.56), 4.0);

    // 3. Beveled upright stem and flowing calligraphic Bézier flag(s) with crisp dark contrast edge.
    const stemX = 21.5;
    const stemH = 104;
    if (hasStem) {
      const stemGrad = gradient(ctx, stemX - 5, -stemH, stemX + 7, 0, [
        [0, '#fff'], [0.22, color], [0.68, '#28459e'], [1, '#121c4e'],
      ]);
      ctx.save();
      ctx.strokeStyle = rgba(color, 0.44);
      ctx.lineWidth = 15;
      ctx.lineCap = 'round';
      ctx.beginPath();
      ctx.moveTo(stemX, -6);
      ctx.lineTo(stemX, -stemH);
      ctx.stroke();
      ctx.strokeStyle = '#091130f0';
      ctx.lineWidth = 11;
      ctx.beginPath();
      ctx.moveTo(stemX, -6);
      ctx.lineTo(stemX, -stemH);
      ctx.stroke();
      ctx.restore();

      polygon(ctx, [stemX - 4, -4, stemX + 5.5, -4, stemX + 5.5, -stemH, stemX - 4, -stemH], stemGrad, '#fff', 1.5);
      polygon(ctx, [stemX - 1.2, -8, stemX - 1.2, -stemH + 3], null, '#fffef4e8', 1.9);

      for (let f = 0; f < flagCount; f++) {
        const fy = -stemH + f * 24;
        const flagGrad = gradient(ctx, stemX, fy, stemX + 44, fy + 58, [
          [0, '#fffef2'], [0.28, color], [0.76, '#394ca8'], [1, color],
        ]);
        ctx.save();
        ctx.beginPath();
        ctx.moveTo(stemX + 2, fy);
        ctx.bezierCurveTo(stemX + 30, fy + 10, stemX + 50, fy + 28, stemX + 38, fy + 57);
        ctx.bezierCurveTo(stemX + 40, fy + 34, stemX + 25, fy + 19, stemX + 2, fy + 15);
        ctx.closePath();
        ctx.strokeStyle = rgba(color, 0.36);
        ctx.lineWidth = 10;
        ctx.lineJoin = 'round';
        ctx.stroke();
        ctx.fillStyle = flagGrad;
        ctx.fill();
        ctx.strokeStyle = '#0a1338e8';
        ctx.lineWidth = 2.6;
        ctx.stroke();
        ctx.beginPath();
        ctx.moveTo(stemX + 2, fy + 1);
        ctx.bezierCurveTo(stemX + 30, fy + 11, stemX + 49, fy + 28, stemX + 38, fy + 55);
        ctx.strokeStyle = '#fff9ebea';
        ctx.lineWidth = 2.0;
        ctx.stroke();
        ctx.restore();
      }
      glint(ctx, stemX, -stemH + 2, 8.0, '#fff', 1.35);
    }

    // 4. Sculpted 3D tilted crystal-enamel notehead with dark-sapphire contrast rim centered strictly at (0, 0).
    const rx = isWhole ? 32 : 28.5;
    const ry = isWhole ? 19.5 : 21;
    const tilt = isWhole ? -0.06 : -0.32;
    ctx.save();
    ctx.rotate(tilt);
    ctx.beginPath();
    ctx.ellipse(0, 2.2, rx + 4.0, ry + 4.2, 0, 0, TAU);
    ctx.fillStyle = '#080f2ef2';
    ctx.fill();

    const headGrad = gradient(ctx, -rx, -ry, rx * 0.7, ry, [
      [0, '#fff'], [0.22, '#fffdf4'], [0.46, color], [0.85, '#2b3d91'], [1, '#101744'],
    ]);
    ctx.beginPath();
    ctx.ellipse(0, 0, rx, ry, 0, 0, TAU);
    ctx.fillStyle = headGrad;
    ctx.fill();

    if (isHollow) {
      // Classic hollow oval cutout for half / dotted-half / whole durations.
      ctx.beginPath();
      ctx.ellipse(0, 0, rx * 0.56, ry * 0.50, 0, 0, TAU);
      ctx.fillStyle = '#091234f4';
      ctx.fill();
      ctx.strokeStyle = '#fffdf0d4';
      ctx.lineWidth = 2.1;
      ctx.stroke();
    } else {
      ctx.beginPath();
      ctx.ellipse(-2.5, -4, rx * 0.7, ry * 0.52, 0, 0, TAU);
      ctx.fillStyle = '#ffffff75';
      ctx.fill();
    }

    ctx.beginPath();
    ctx.ellipse(0, 0, rx, ry, 0, 0, TAU);
    ctx.strokeStyle = '#fffef4';
    ctx.lineWidth = 2.9;
    ctx.stroke();
    ctx.restore();

    // 5. Raised pearl augmentation dot for dotted notes so it pops cleanly above the crystal deck.
    if (hasDot) {
      const dx = rx + 16;
      const dy = -6;
      glow(ctx, halo, dx, dy, 19, 19, 0.74);
      ellipse(ctx, dx, dy, 9.6, 9.6, '#081030f5', rgba(color, 0.92), 1.4);
      ellipse(ctx, dx, dy, 6.9, 6.9, '#fffdf4', color, 1.5);
    }

    glint(ctx, -11, -8.5, 10, '#fff', 1.25);
    glint(ctx, -64, -12, 8.5, '#fff', 1.35);
  });
}

function endRing(color, halo, dpi) {
  return surface(158, 90, dpi, ctx => {
    glow(ctx, halo, 79, 45, 76, 44);
    ellipse(ctx, 79, 45, 45, 17, '#1e1c34', '#fff6cf', 3);
    ellipse(ctx, 79, 45, 36, 11, null, color, 4);
    diamond(ctx, 79, 45, 14, 8, '#fff');
    for (const x of [33, 125]) diamond(ctx, x, 45, 9, 8, color, '#fff', 2);
  });
}

function receptor(color, halo, dpi) {
  return surface(258, 104, dpi, ctx => {
    ctx.translate(129, 52);
    glow(ctx, halo, 0, 0, 127, 52, 0.47);
    ellipse(ctx, 0, 0, 86, 24, '#060d26eb', rgba(color, 0.66), 1.8);
    ellipse(ctx, 0, 0, 75, 18, rgba(color, 0.12), color, 2.5);
    ellipse(ctx, 0, 0, 67, 13, null, rgba(color, 0.6), 1);
    for (const side of [-1, 1]) {
      ctx.save();
      ctx.scale(side, 1);
      polygon(ctx, [107,0, 79,10, 87,0, 79,-10], color, WHITE, 1.2);
      polygon(ctx, [63,0, 14,1.5, 14,-1.5], color);
      polygon(ctx, [19,-26, 49,-22, 74,-15], null, WHITE, 1.8);
      polygon(ctx, [19,26, 49,22, 74,15], null, WHITE, 1.8);
      ctx.restore();
    }
    diamond(ctx, 0, 0, 17, 9, '#08142d', color, 2.3);
    diamond(ctx, 0, 0, 8, 4, WHITE);
    glint(ctx, -32, -23, 5);
  });
}

function impact(color, halo, dpi) {
  return surface(390, 242, dpi, ctx => {
    ctx.translate(195, 180);
    glow(ctx, halo, 0, -12, 156, 69, 0.56);
    glow(ctx, halo, 0, -31, 98, 145, 0.4);
    glow(ctx, halo, 0, -2, 182, 10, 0.73);
    const ray = gradient(ctx, 0, -155, 0, 4, [
      [0, rgba(color, 0)], [0.54, rgba(color, 0.49)], [0.94, '#fffadd'], [1, '#fff'],
    ]);
    for (let i = -6; i <= 6; i++) {
      const height = 68 + Math.cos(i * 4.3) * 32 + (6 - Math.abs(i)) * 9;
      const spread = i * 21;
      polygon(ctx, [i*5-5,3, spread-3,-height, spread+4,-height, i*5+4,2], ray);
      polygon(ctx, [i*6,0, spread,-height], null, ray, 1.7);
    }
    const pearl = ctx.createRadialGradient(0, 0, 4, 0, 0, 46);
    pearl.addColorStop(0, '#fff');
    pearl.addColorStop(0.43, '#fffef8e0');
    pearl.addColorStop(1, '#fffef800');
    ellipse(ctx, 0, 0, 83, 27, pearl);
    glint(ctx, 0, 0, 141, '#fff', 0.13);
    glint(ctx, -31, -7, 25, '#fff', 1.85);
    glint(ctx, 54, -6, 16, '#fff', 1.5);
  });
}

function brass(ctx, radius) {
  return gradient(ctx, -radius, 0, radius, 0, [
    [0,'#8f4a25'], [0.05,'#ffe999'], [0.10,'#9a501f'], [0.21,'#512f29'],
    [0.30,'#e49f4b'], [0.39,'#fff4bd'], [0.44,'#ffdf86'],
    [0.54,'#bb6f32'], [0.62,'#7b402b'], [0.69,'#efad62'],
    [0.76,'#fff6b8'], [0.85,'#be7138'], [0.95,'#fff5c3'], [1,'#8d482b'],
  ]);
}

function astrolabe(dpi, halos) {
  return surface(280, 280, dpi, ctx => {
    ctx.translate(140, 140);
    const metal = brass(ctx, 99);
    const sky = ctx.createRadialGradient(-10, -25, 2, 0, 0, 96);
    sky.addColorStop(0, '#302c66');
    sky.addColorStop(0.56, '#131743');
    sky.addColorStop(1, '#060c25');
    const edge = gradient(ctx, -80, -85, 80, 86, [
      [0,'#ffbf56'], [0.22,'#fff9bd'], [0.40,'#bc702e'], [0.54,'#fff9cc'],
      [0.68,'#97603a'], [0.88,'#ffc26e'], [1,'#fcffd4'],
    ]);
    glow(ctx, halos[1], 0, 0, 138, 138, 0.54);
    ellipse(ctx, 0, 0, 99, 99, '#121336dd', '#ffe39999', 1);
    ellipse(ctx, 0, 0, 96, 96, edge, '#6d3d2b', 1);
    ellipse(ctx, 0, 0, 93, 93, metal, '#fff5c9', 1.2);
    ellipse(ctx, 0, 0, 90, 90, '#181a41', '#713b1d', 1);
    ellipse(ctx, 0, 0, 87, 87, sky, metal, 1);
    ellipse(ctx, 0, 0, 70, 70, null, edge, 1.9);
    ellipse(ctx, 0, 0, 67, 67, null, '#c19060', 0.65);
    // Engraved minute scale and four compass points.
    for (let i = 0; i < 60; i++) {
      const a = i * TAU / 60;
      const r = i % 5 ? 63 : 59;
      polygon(ctx, [r*Math.cos(a), r*Math.sin(a), 66*Math.cos(a), 66*Math.sin(a)],
        null, i % 5 ? '#ffdb9290' : '#ffeba8', i % 5 ? 0.8 : 1.45);
    }
    for (let i = 0; i < 4; i++) {
      ctx.rotate(Math.PI/2);
      polygon(ctx, [-29,-91, -15,-101, 0,-99, 15,-101, 29,-91, 9,-94, 0,-89, -9,-94],
        '#6c4225', '#fff3c4', 1);
      diamond(ctx, 0, -98, 10, 19, '#f1b85b', '#ffedbd', 1.2);
      diamond(ctx, 0, -98, 6.5, 13, '#17225e', '#754320', 1.2);
      diamond(ctx, 0, -98, 4, 9, '#ff9cce', '#fff7c6', 1);
      glint(ctx, 0, -100, 5, WHITE, 1.35);
      diamond(ctx, 0, -83, 3.1, 5.4, '#ffe59e');
    }
    for (let i = 0; i < 12; i++) {
      ctx.rotate(TAU / 12);
      polygon(ctx, [0,-86, 0,-71], null, '#ffd4919c', 1);
    }
    glint(ctx, -53, -78, 9, '#fff', 1.35);
    glint(ctx, 68, 64, 8, '#fff', 1.28);
  });
}

function spotBeam(color) {
  return surface(176, 502, 1, ctx => {
    // A feathered cone with two bright inner folds. It is rotated around
    // the lamp at the bottom rather than redrawing a gradient every frame.
    const lit = gradient(ctx, 0, 0, 0, 500, [
      [0, rgba(color,0)], [0.3, rgba(color,0.28)], [0.78, rgba(color,0.66)], [1, '#fff5ce'],
    ]);
    for (let i = 0; i < 9; i++) {
      const r = 87 - i * 8;
      ctx.globalAlpha = i === 0 ? 0.03 : 0.12;
      polygon(ctx,[88-r,0,88+r,0,96,500,80,500],lit);
    }
    ctx.globalAlpha = 0.22;
    polygon(ctx, [41,0,45,0,87,500,85,500], lit);
    polygon(ctx, [117,0,131,0,92,500,89,500], lit);
  });
}

function reflection(head, color) {
  return surface(248, 96, 1, ctx => {
    ctx.translate(124, 18);
    ctx.scale(1, -0.58);
    ctx.drawImage(head, -124, -160, 248, 216);
    ctx.setTransform(1,0,0,1,0,0);
    ctx.globalCompositeOperation = 'destination-in';
    ctx.fillStyle = gradient(ctx, 0, 0, 0, 62, [
      [0,'#fff'], [0.36,'#ffffff90'], [0.8,'#ffffff12'], [1,'#fff0'],
    ]);
    ctx.fillRect(0, 0, 248, 96);
    ctx.globalCompositeOperation = 'source-over';
    const glimmer = gradient(ctx,0,10,0,70,[[0,rgba(color,0.58)],[1,rgba(color,0)]]);
    for (const x of [52, 98, 124, 150, 194]) {
      const u = x === 124 ? 28 : 9;
      polygon(ctx, [x-u,10, x+u,10, x,78], glimmer);
    }
  });
}

function staffTrail(dpi) {
  return surface(488, 252, dpi, ctx => {
    const ink = gradient(ctx, 0, 0, 488, 0, [
      [0, '#ffdb825e'], [0.28, '#fff1b5ed'], [0.57, '#ffbd65b8'], [1, '#ffeaaf00'],
    ]);
    const glowInk = gradient(ctx, 0, 0, 488, 0, [
      [0,'#ffa46444'], [0.48,'#ffb25755'], [1,'#ffc56b00'],
    ]);
    for (let i = 0; i < 5; i++) {
      ctx.beginPath();
      ctx.moveTo(0, 60 + 11*i);
      ctx.bezierCurveTo(127, 175 + 9*i, 304, 224 + 5*i, 488, 105);
      ctx.lineWidth = 5;
      ctx.strokeStyle = glowInk;
      ctx.stroke();
      ctx.lineWidth = i === 0 || i === 4 ? 1.8 : 1.15;
      ctx.strokeStyle = ink;
      ctx.stroke();
    }
  });
}

// The stationary spill of the stage lights is the largest part of the effect.
// Bake it once at half resolution. Only one moving beam per side is needed.
function stageLights(side, halos, beams, colors) {
  return surface(488, 540, 0.6, ctx => {
    ctx.globalCompositeOperation = 'lighter';
    glow(ctx, halos[side], 96, 399, 209, 200, 0.23);
    for (const [x, y, angle] of [[26, 482, 0.18], [106, 478, null], [235, 461, -0.21]]) {
      const color = angle === null ? 2 : side;
      if (angle !== null) {
        ctx.save();
        ctx.translate(x, y);
        ctx.rotate(angle);
        ctx.drawImage(beams[side], -88,-502,176,502);
        ctx.restore();
      }
      glow(ctx, halos[color], x,y,78,32,0.79);
      glow(ctx, halos[color], x,y+26,21,72,0.3);
      glint(ctx, x,y,22,WHITE,0.5);
    }
    for (let i = 0; i < 18; i++) {
      const x = i * 87 % 333;
      const y = 98 + i * 203 % 297;
      glint(ctx, x, y, 5 + i%3, i%2 ? WHITE : colors[side], 1.74);
    }
  });
}

export function buildTextures(theme, dpi) {
  const tints = colorsFor(theme);
  const palette = [...tints, ERROR, '#ffffff'];
  const halos = palette.map(light);
  const notations = ['sixteenth', 'eighth', 'dotted_eighth', 'quarter', 'dotted_quarter', 'half', 'dotted_half', 'whole'];
  const glyphs = {};
  for (const notation of notations) {
    glyphs[notation] = tints.map((color, i) => noteGlyph(color, halos[i], notation, dpi));
  }
  const beams = tints.map(spotBeam);
  return {
    tints, halos,
    shadow: light('#01031b'),
    dial: astrolabe(dpi, halos),
    glyphs,
    beams,
    lightBanks: [0, 1].map(side => stageLights(side, halos, beams, tints)),
    staff: staffTrail(dpi),
    reflections: [
      reflection(glyphs.quarter[0], tints[0]),
      reflection(glyphs.quarter[1], tints[1]),
      reflection(glyphs.half[2], tints[2]),
    ],
    targets: tints.slice(0, 2).map((color, i) => receptor(color, halos[i], dpi)),
    tail: endRing(tints[2], halos[2], dpi),
    bursts: tints.map((color, i) => impact(color, halos[i], dpi)),
  };
}

function paintRailBed(ctx, textures, theme) {
  const { tints, halos } = textures;
  const y0 = FAR_Y;
  const y1 = H + 2;
  const strip = (i, z, w, fill) => polygon(ctx, [
    rail(i - w, y0), y0, rail(i + w, y0), y0, rail(i + z, y1), y1, rail(i - z, y1), y1,
  ], fill);
  // Dark polished floor in the center, with colored reflection at each edge.
  strip(2, 2.16, 2.16, '#03051cbe');
  strip(2, 2, 2, gradient(ctx, 0, y0, 0, H, [
    [0, '#2f4477a6'], [0.23, '#151c41e5'], [0.67, '#080e2af0'], [1, '#02051bf8'],
  ]));
  for (let i = 0; i < 4; i++) {
    const c = tints[i < 2 ? 0 : 1];
    strip(i + 0.5, 0.495, 0.495, gradient(ctx, 0, y0, 0, H, [
      [0, rgba(c, 0.03)], [0.33, rgba(theme.accent, 0.035)],
      [0.82, rgba(c, i === 0 || i === 3 ? 0.12 : 0.07)], [1, rgba(c, 0.02)],
    ]));
    strip(i + 0.5, 0.009, 0.009, rgba(c, 0.07));
    for (const offset of [0.032, 0.968]) strip(i + offset, 0.027, 0.027, rgba(c, 0.055));
  }
  for (let i = 0; i <= 4; i++) {
    const color = i === 2 ? '#c4caef' : tints[i < 2 ? 0 : 1];
    const outer = i === 0 || i === 4;
    const s = i === 0 ? -1 : 1;
    if (outer) {
      strip(i + 0.077 * s, 0.074, 0.074, '#09112ddd');
      strip(i + 0.077 * s, 0.058, 0.058, gradient(ctx, 0, y0, 0, H, [
        [0, '#fff'], [0.37, '#28334b'], [0.6, color], [0.87, '#08072a'], [1, color],
      ]));
      strip(i + 0.133 * s, 0.006, 0.01, '#ffe4b0');
      strip(i + 0.108 * s, 0.011, 0.018, '#1a203b');
      strip(i + 0.075 * s, 0.026, 0.02, '#131529cc');
      strip(i + 0.047 * s, 0.008, 0.009, '#fff');
      strip(i + 0.017 * s, 0.014, 0.018, color);
      strip(i + 0.19 * s, 0.004, 0.005, rgba(color, 0.85));
      for (let k = 0; k < 28; k++) {
        const t = k / 28;
        const y = y0 + (y1 - y0) * t / (2.2 - 1.2 * t);
        const x = rail(i + 0.075 * s, y);
        const u = (0.22 + 0.78 * t) * (k % 4 ? 3 : 5);
        diamond(ctx, x, y, u, u * 0.94, k % 4 ? color : WHITE);
      }
    }
    strip(i, outer ? 0.028 : 0.013, 0.015, rgba(color, 0.27));
    strip(i, outer ? 0.006 : 0.0037, 0.009, outer ? WHITE : rgba(color, 0.76));
  }

  // The floor ends at the same vanishing star as the painted hall.
  ctx.globalCompositeOperation = 'destination-in';
  ctx.fillStyle = gradient(ctx, 0, y0, 0, y0 + 99, [[0, '#fff0'], [0.28, '#fff7'], [1, '#fff']]);
  ctx.fillRect(0, 0, W, H);
  ctx.globalCompositeOperation = 'source-over';
  for (let i = 0; i < 4; i++) {
    const x = rail(i + 0.5, LINE_Y);
    const c = tints[i < 2 ? 0 : 1];
    glow(ctx, halos[i < 2 ? 0 : 1], x, LINE_Y, 162, 46, 0.32);
    const keyY = LINE_Y + 75;
    polygon(ctx, [x-47,keyY, x-26,keyY-22, x+26,keyY-22, x+47,keyY, x+26,keyY+22, x-26,keyY+22],
      '#070b24dc', rgba(c, 0.72), 1.3);
    for (const side of [-1, 1]) {
      polygon(ctx, [x+54*side,keyY-7, x+62*side,keyY, x+54*side,keyY+7], null, c, 1.6);
      diamond(ctx, x + 77 * side, keyY, 3.5, 3.5, c);
    }
  }
  const left = rail(0, LINE_Y);
  const right = rail(4, LINE_Y);
  const rim = gradient(ctx, left, 0, right, 0, [
    [0, tints[0]], [0.4, '#d8f3ff'], [0.5, WHITE], [0.6, '#fff3fe'], [1, tints[1]],
  ]);
  polygon(ctx, [left-41,LINE_Y, right+41,LINE_Y], null, '#080b28', 12);
  polygon(ctx, [left-41,LINE_Y, right+41,LINE_Y], null, rim, 5.4);
  polygon(ctx, [left-41,LINE_Y-1, right+41,LINE_Y-1], null, WHITE, 1.9);
  polygon(ctx, [left-44,LINE_Y+8, right+44,LINE_Y+8], null, '#ffdd9cba', 1.2);
  for (let i = 0; i <= 4; i++) {
    const side = i < 2 ? 0 : 1;
    const x = rail(i, LINE_Y);
    const outer = i === 0 || i === 4;
    if (outer) {
      ctx.save();
      ctx.translate(x, LINE_Y);
      ctx.scale(i === 4 ? 1 : -1, 1);
      const c = tints[side];
      polygon(ctx, [11,0, 107,-24, 74,5, 26,13, 14,34], '#081328ec', '#ffe4b4', 1.8);
      polygon(ctx, [33,0, 96,-18, 73,0], c, '#fff', 1.3);
      polygon(ctx, [22,16, 79,9, 48,21], c);
      diamond(ctx, 23, 0, 20, 19, '#202641', '#ffdd91', 2.1);
      diamond(ctx, 23, 0, 12, 12, c, WHITE, 1.8);
      glint(ctx, 23, 0, 9);
      ctx.restore();
    } else {
      diamond(ctx, x, LINE_Y, 12, 14, '#0c1636', '#ffda90', 1.7);
      diamond(ctx, x, LINE_Y, 6, 7, WHITE);
    }
  }
}

export function buildBackdrop(hall, textures, theme, dpi) {
  const deck = surface(W, H, dpi, ctx => paintRailBed(ctx, textures, theme));
  return surface(W, H, dpi, ctx => {
    if (hall.complete && hall.naturalWidth) ctx.drawImage(hall, 0, 0, W, H);
    else {
      ctx.fillStyle = '#0a1038';
      ctx.fillRect(0, 0, W, H);
    }
    ctx.fillStyle = gradient(ctx, 0, 0, 0, H, [
      [0, '#040427d9'], [0.14, '#06093045'], [0.35, '#0a0b270a'],
      [0.73, '#05062838'], [1, '#050628cc'],
    ]);
    ctx.fillRect(0, 0, W, H);
    ctx.drawImage(deck, 0, 0, W, H);
    if (theme.id === 'theme_swan') {
      glow(ctx, textures.halos[0], W/2, 219, 104, 68, 0.16);
    } else {
      glow(ctx, textures.halos[2], W/2, 218, 224, 30, 0.34);
      glint(ctx, W/2, 218, 22, '#fffcee', 1.28);
    }
  });
}
