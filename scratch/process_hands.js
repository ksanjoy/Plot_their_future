const sharp = require('C:/Users/malli/OneDrive/Desktop/PLOTTHEIRFUTURE/Plot_their_future/frontend/web/node_modules/sharp');
const inputPath = 'C:/Users/malli/.gemini/antigravity/brain/d73ebe37-f68c-4573-9996-b183a3281235/.user_uploaded/media_1795675531303_5b7bee01.jpg';
const outputPath = 'C:/Users/malli/OneDrive/Desktop/PLOTTHEIRFUTURE/Plot_their_future/frontend/mobile/assets/images/hands_holding.png';

async function processHands() {
  const image = sharp(inputPath);
  const { data, info } = await image.raw().toBuffer({ resolveWithObject: true });
  const w = info.width, h = info.height;

  function isBgPixel(r, g, b) {
    const max = Math.max(r, g, b);
    const min = Math.min(r, g, b);
    return (max - min) <= 12 && min >= 185;
  }

  const isBg = new Uint8Array(w * h);
  const queue = new Int32Array(w * h);
  let qHead = 0, qTail = 0;

  function add(idx) {
    if (!isBg[idx]) {
      const r = data[idx * 3], g = data[idx * 3 + 1], b = data[idx * 3 + 2];
      if (isBgPixel(r, g, b)) {
        isBg[idx] = 1;
        queue[qTail++] = idx;
      }
    }
  }

  for (let x = 0; x < w; x++) {
    add(x);
    add((h - 1) * w + x);
  }
  for (let y = 0; y < h; y++) {
    add(y * w);
    add(y * w + (w - 1));
  }

  const dx = [1, -1, 0, 0];
  const dy = [0, 0, 1, -1];
  while (qHead < qTail) {
    const curr = queue[qHead++];
    const cx = curr % w;
    const cy = Math.floor(curr / w);

    for (let i = 0; i < 4; i++) {
      const nx = cx + dx[i];
      const ny = cy + dy[i];
      if (nx >= 0 && nx < w && ny >= 0 && ny < h) {
        const nidx = ny * w + nx;
        if (!isBg[nidx]) {
          const r = data[nidx * 3], g = data[nidx * 3 + 1], b = data[nidx * 3 + 2];
          if (isBgPixel(r, g, b)) {
            isBg[nidx] = 1;
            queue[qTail++] = nidx;
          }
        }
      }
    }
  }

  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const idx = y * w + x;
      if (!isBg[idx]) {
        const r = data[idx * 3], g = data[idx * 3 + 1], b = data[idx * 3 + 2];
        const max = Math.max(r, g, b);
        const min = Math.min(r, g, b);
        if ((max - min) <= 5 && min >= 200) {
          isBg[idx] = 1;
        }
      }
    }
  }

  const outData = Buffer.alloc(w * h * 4);
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const idx = y * w + x;
      const oIdx = idx * 4;
      const r = data[idx * 3];
      const g = data[idx * 3 + 1];
      const b = data[idx * 3 + 2];

      if (isBg[idx]) {
        outData[oIdx] = 0;
        outData[oIdx + 1] = 0;
        outData[oIdx + 2] = 0;
        outData[oIdx + 3] = 0;
      } else {
        let bgCount = 0;
        for (let ox = -1; ox <= 1; ox++) {
          for (let oy = -1; oy <= 1; oy++) {
            if (ox === 0 && oy === 0) continue;
            const nx = x + ox, ny = y + oy;
            if (nx >= 0 && nx < w && ny >= 0 && ny < h && isBg[ny * w + nx]) {
              bgCount++;
            }
          }
        }

        let alpha = 255;
        if (bgCount > 0) {
          const max = Math.max(r, g, b);
          const min = Math.min(r, g, b);
          const diff = max - min;
          if (diff < 15 && min > 180) {
            alpha = Math.max(0, Math.min(255, Math.round((diff / 15) * 255)));
          }
        }

        outData[oIdx] = r;
        outData[oIdx + 1] = g;
        outData[oIdx + 2] = b;
        outData[oIdx + 3] = alpha;
      }
    }
  }

  // Find exact bounds of the hands
  let minY = h, maxY = 0, minX = w, maxX = 0;
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const a = outData[(y * w + x) * 4 + 3];
      if (a > 30) {
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
      }
    }
  }

  const padY = 4;
  const extractY = Math.max(0, minY - padY);
  const extractH = Math.min(h - extractY, (maxY - minY + 1) + padY * 2);
  const extractX = minX;
  const extractW = maxX - minX + 1;

  await sharp(outData, { raw: { width: w, height: h, channels: 4 } })
    .extract({ left: extractX, top: extractY, width: extractW, height: extractH })
    .png()
    .toFile(outputPath);

  console.log(`Saved exact tight crop: left=${extractX}, width=${extractW}, top=${extractY}, height=${extractH} to ${outputPath}`);
}

processHands().catch(console.error);
