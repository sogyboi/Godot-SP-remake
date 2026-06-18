const fs = require('fs');
const path = require('path');
const { createCanvas, loadImage } = require('canvas');

async function main() {
  const PROJECT = 'C:\\Users\\kylep\\Documents\\godot-spirit-stone-remake';
  const SPRITES_DIR = path.join(PROJECT, 'ref', 'sprites');
  const JSON_PATH = path.join(PROJECT, 'ref', 'assets', 'block_reconstructed_parsed.json');
  const CROPS_DIR = path.join(PROJECT, 'ref', 'assets', 'og_gimmick_crops');

  const data = JSON.parse(fs.readFileSync(JSON_PATH, 'utf8'));

  // Load spritesheets
  const textureToFile = {
    'block_0.png': 'block.png',
    'block_2.png': 'block2.png',
    'block_1.png': 'block3.png',
  };
  const sheets = {};
  for (const [texName, fileName] of Object.entries(textureToFile)) {
    const p = path.join(SPRITES_DIR, fileName);
    if (fs.existsSync(p)) sheets[texName] = await loadImage(p);
  }

  // Build lookup
  const blockRects = {};
  for (const sprite of data.sprites) {
    const name = sprite.sprite_name;
    const tex = sprite.source_texture;
    if (sheets[tex]) blockRects[name] = { sheet: sheets[tex], rect: sprite.rect, offset: sprite.offset };
  }

  // Load gimmick crops
  const gimmickImages = {};
  if (fs.existsSync(CROPS_DIR)) {
    for (const fn of fs.readdirSync(CROPS_DIR)) {
      if (fn.endsWith('.png')) gimmickImages[fn.replace('.png', '')] = await loadImage(path.join(CROPS_DIR, fn));
    }
  }

  // === IDA _NAME_SPR_BLOCK_ table ===
  // All 32 block types with their sprite names and category info
  const ALL_BLOCKS = [
    { id: 0,  name: 'Red',          sprite: 'block_red.png',           cat: 'BASE COLORS',     gimmick: 'normal',    desc: 'Normal red block' },
    { id: 1,  name: 'Blue',         sprite: 'block_blue.png',          cat: 'BASE COLORS',     gimmick: 'normal',    desc: 'Normal blue block' },
    { id: 2,  name: 'Green',        sprite: 'block_green.png',         cat: 'BASE COLORS',     gimmick: 'normal',    desc: 'Normal green block' },
    { id: 3,  name: 'Yellow',       sprite: 'block_yellow.png',        cat: 'BASE COLORS',     gimmick: 'normal',    desc: 'Normal yellow block' },
    { id: 4,  name: 'Rainbow',      sprite: 'block_rainbow.png',       cat: 'BASE COLORS',     gimmick: 'rainbow',   desc: 'Matches any color' },
    { id: 5,  name: 'Sword',        sprite: 'block_sword.png',         cat: 'PLAYER SKILLS',   gimmick: 'sword',     desc: 'Double unit damage' },
    { id: 6,  name: 'Potion',       sprite: 'block_potion.png',        cat: 'PLAYER SKILLS',   gimmick: 'potion',    desc: 'Heal unit HP' },
    { id: 7,  name: 'Bomb',         sprite: 'block_bomb.png',          cat: 'PLAYER SKILLS',   gimmick: 'bomb',      desc: 'Area smash damage' },
    { id: 8,  name: 'Arrow',        sprite: 'block_arrow.png',         cat: 'PLAYER SKILLS',   gimmick: 'arrow',     desc: 'Hit enemy' },
    { id: 9,  name: 'Holy Water',   sprite: 'block_holywater.png',     cat: 'PLAYER SKILLS',   gimmick: 'holywater', desc: 'Burn enemy' },
    { id: 10, name: 'Devil',        sprite: 'block_devil0.png',        cat: 'PLAYER SKILLS',   gimmick: 'devil',     desc: 'Dark curse' },
    { id: 11, name: 'X Block',      sprite: 'block_x.png',             cat: 'PLAYER SKILLS',   gimmick: 'x',         desc: 'Immutable block' },
    { id: 12, name: 'Lightning',    sprite: 'block_blackhole_lightning_0.png', cat: 'PLAYER SKILLS', gimmick: 'lightning', desc: 'Hits multiple enemies' },
    { id: 13, name: 'Dark HW',      sprite: 'block_devilholywater.png', cat: 'PLAYER SKILLS',  gimmick: 'darkhw',    desc: 'Poison variant' },
    { id: 14, name: 'Hammer',       sprite: 'block_hammer.png',        cat: 'PLAYER SKILLS',   gimmick: 'hammer',    desc: 'Break adjacent' },
    { id: 15, name: 'Skull',        sprite: 'block_skull.png',         cat: 'SPECIAL BLOCKS',  gimmick: 'skull',     desc: 'Death timer' },
    { id: 16, name: 'Bubble',       sprite: 'block_bubble.png',        cat: 'SPECIAL BLOCKS',  gimmick: 'bubble',    desc: 'Floats upward' },
    { id: 17, name: 'Ignition',     sprite: 'block_ignition0.png',     cat: 'SPECIAL BLOCKS',  gimmick: 'ignition',  desc: 'Chain reaction' },
    { id: 18, name: 'Brush',        sprite: 'block_brush.png',         cat: 'SPECIAL BLOCKS',  gimmick: 'brush',     desc: 'Paints neighbors' },
    { id: 19, name: 'Shield',       sprite: null,                      cat: 'SPECIAL BLOCKS',  gimmick: 'shield',    desc: '5-hit shield' },
    { id: 20, name: 'Wood',         sprite: 'block_wood.png',          cat: 'STAGE OBSTACLES', gimmick: 'wood',      desc: 'Destructible wall' },
    { id: 21, name: 'Fire Buff',    sprite: null,                      cat: 'STAGE OBSTACLES', gimmick: 'fire',      desc: 'Power-up fire' },
    { id: 22, name: 'FA Red',       sprite: 'block_fa_r.png',          cat: 'STAGE OBSTACLES', gimmick: 'fixed',     desc: 'Floor-anchored red' },
    { id: 23, name: 'FA Blue',      sprite: 'block_fa_b.png',          cat: 'STAGE OBSTACLES', gimmick: 'fixed',     desc: 'Floor-anchored blue' },
    { id: 24, name: 'FA Green',     sprite: 'block_fa_g.png',          cat: 'STAGE OBSTACLES', gimmick: 'fixed',     desc: 'Floor-anchored green' },
    { id: 25, name: 'FA Yellow',    sprite: 'block_fa_y.png',          cat: 'STAGE OBSTACLES', gimmick: 'fixed',     desc: 'Floor-anchored yellow' },
    { id: 26, name: 'Smog',         sprite: 'block_smog.png',          cat: 'STAGE OBSTACLES', gimmick: 'smog',      desc: 'Obscuring fog' },
    { id: 27, name: 'Debuff',       sprite: null,                      cat: 'STAGE OBSTACLES', gimmick: 'debuff',    desc: 'Applies debuff' },
    { id: 28, name: 'Cannon',       sprite: 'block_canon_base.png',    cat: 'STAGE OBSTACLES', gimmick: 'cannon',    desc: 'Fires cannonballs' },
    { id: 29, name: 'Anchor Lv2',   sprite: 'block_anchor2.png',       cat: 'STAGE OBSTACLES', gimmick: 'anchor',    desc: 'Heavy 3-5 hits' },
    { id: 30, name: 'Anchor Lv1',   sprite: 'block_anchor1.png',       cat: 'STAGE OBSTACLES', gimmick: 'anchor_light', desc: 'Light anchored' },
    { id: 31, name: 'Ghost',        sprite: 'block_ghost.png',         cat: 'STAGE OBSTACLES', gimmick: 'ghost',     desc: 'Phases through' },
  ];

  // Power-up variants (ice/enhanced)
  const POWER_VARIANTS = [
    { name: 'Sword Power',   sprite: 'block_sword_power.png',   original: 'block_sword.png' },
    { name: 'Potion Power',  sprite: 'block_potion_power.png',  original: 'block_potion.png' },
    { name: 'Bomb Power',    sprite: 'block_bomb_power.png',    original: 'block_bomb.png' },
    { name: 'Arrow Power',   sprite: 'block_arrow_power.png',   original: 'block_arrow.png' },
  ];

  // Ring select sprites
  const RING_SPRITES = [
    'block_ring_red.png', 'block_ring_blue.png', 'block_ring_green.png',
    'block_ring_yellow.png', 'block_ring_rainbow.png'
  ];

  // Stage gimmick overlays (from crops)
  const GIMMICK_CROPS = [
    { name: 'Lock Plate',     file: 'lock_plate',    desc: 'Chain/lock overlay' },
    { name: 'Ivy',            file: 'ivy',            desc: 'Ivy wrap overlay' },
    { name: 'Ice',            file: 'ice',            desc: 'Ice/enhanced overlay' },
    { name: 'Bone Skull',     file: 'bone_skull',     desc: 'Bone frame overlay' },
    { name: 'Bone Pile',      file: 'bone_pile',      desc: 'Bone pile overlay' },
    { name: 'X2 Damage',      file: 'double_x2',      desc: 'Double damage zone' },
    { name: 'Eye Red',        file: 'eye_red',        desc: 'Color cycler eye' },
    { name: 'Eye Purple',     file: 'eye_purple',     desc: 'Alt eye color' },
    { name: 'Shift',          file: 'shift_cyan',     desc: 'Position shifter' },
    { name: 'Pipe Barrel',    file: 'pipe_barrel',    desc: 'Teleport pipe' },
    { name: 'Pipe Gate',      file: 'pipe_gate',      desc: 'Pipe gate/end' },
    { name: 'Door Blue',      file: 'door_blue',      desc: 'Blue door' },
    { name: 'Door Gray',      file: 'door_gray',      desc: 'Gray door' },
    { name: 'Portal Blue',    file: 'portal_blue',    desc: 'Blue portal' },
  ];

  // === LAYOUT ===
  const cols = 8;
  const cell = 82;
  const gap = 8;
  const colW = cell + gap;
  const labelH = 18;
  const titleH = 32;
  const secGap = 26;
  const padX = 30;
  const padY = 20;
  const topPad = 60;

  // Calculate total height
  function calcRows(items) { return Math.ceil(items.length / cols); }

  const sections = [
    { title: 'BASE COLORS', items: ALL_BLOCKS.filter(b => b.cat === 'BASE COLORS') },
    { title: 'PLAYER SKILL BLOCKS', items: ALL_BLOCKS.filter(b => b.cat === 'PLAYER SKILLS') },
    { title: 'SPECIAL BLOCKS', items: ALL_BLOCKS.filter(b => b.cat === 'SPECIAL BLOCKS') },
    { title: 'STAGE OBSTACLES & FIXED BLOCKS', items: ALL_BLOCKS.filter(b => b.cat === 'STAGE OBSTACLES') },
    { title: 'POWER-UP / ICE VARIANTS', items: POWER_VARIANTS.map(v => ({ ...v, isPower: true })) },
    { title: 'RING SELECT SPRITES', items: RING_SPRITES.map(s => ({ name: s, sprite: s, cat: '', isRing: true })) },
    { title: 'GIMMICK OVERLAY CROPS (Recovered from SDT)', items: GIMMICK_CROPS.map(g => ({ ...g, isCrop: true })) },
  ];

  let totalH = topPad + padY * 2;
  for (const sec of sections) {
    totalH += titleH + 6;
    totalH += calcRows(sec.items) * (cell + labelH + 4);
    totalH += secGap;
  }

  const totalW = cols * colW + padX * 2;

  // === RENDER ===
  const canvas = createCanvas(totalW, totalH);
  const ctx = canvas.getContext('2d');

  // Dark background
  ctx.fillStyle = '#181824';
  ctx.fillRect(0, 0, totalW, totalH);

  // Subtle grid
  ctx.fillStyle = '#1c1c2e';
  for (let y = 0; y < totalH; y += 40) {
    ctx.fillRect(0, y, totalW, 1);
  }

  let y = topPad;

  for (const sec of sections) {
    // Section header
    ctx.fillStyle = '#282840';
    ctx.beginPath();
    roundRect(ctx, padX - 4, y - 4, cols * colW + 8, titleH + 4, 5);
    ctx.fill();

    ctx.fillStyle = '#ffcd70';
    ctx.font = 'bold 15px Arial';
    ctx.fillText(sec.title, padX + 10, y + 19);
    y += titleH + 6;

    const items = sec.items;
    const rows = calcRows(items);

    for (let i = 0; i < items.length; i++) {
      const col = i % cols;
      const row = Math.floor(i / cols);
      const bx = padX + col * colW;
      const by = y + row * (cell + labelH + 4);

      // Cell bg
      ctx.fillStyle = '#202036';
      ctx.beginPath();
      roundRect(ctx, bx + 1, by + 1, cell - 2, cell - 2, 5);
      ctx.fill();

      if (sec.items[i].isCrop) {
        // Gimmick crop image
        const crop = gimmickImages[items[i].file];
        if (crop) {
          const sc = Math.min((cell - 12) / crop.width, (cell - 12) / crop.height, 1);
          const dw = Math.round(crop.width * sc);
          const dh = Math.round(crop.height * sc);
          ctx.drawImage(crop, bx + (cell - dw) / 2, by + (cell - dh) / 2, dw, dh);
          ctx.strokeStyle = 'rgba(100, 190, 255, 0.4)';
          ctx.lineWidth = 1;
          ctx.strokeRect(bx + 3, by + 3, cell - 6, cell - 6);
        } else {
          ctx.fillStyle = '#333';
          ctx.fillRect(bx + 10, by + 10, cell - 20, cell - 20);
          ctx.fillStyle = '#666';
          ctx.font = '9px Arial';
          ctx.textAlign = 'center';
          ctx.fillText(items[i].name, bx + cell/2, by + cell/2);
          ctx.textAlign = 'left';
        }
      } else if (sec.items[i].sprite && blockRects[items[i].sprite]) {
        // Actual sprite crop
        const entry = blockRects[items[i].sprite];
        const r = entry.rect;
        const iw = Math.min(r.w, entry.sheet.width - r.x);
        const ih = Math.min(r.h, entry.sheet.height - r.y);
        if (iw > 0 && ih > 0) {
          const sc = Math.min((cell - 12) / iw, (cell - 12) / ih);
          const dw = Math.round(iw * sc);
          const dh = Math.round(ih * sc);
          ctx.drawImage(entry.sheet, r.x, r.y, iw, ih, bx + (cell - dw) / 2, by + (cell - dh) / 2, dw, dh);
          ctx.strokeStyle = 'rgba(180, 180, 200, 0.3)';
          ctx.lineWidth = 1;
          ctx.strokeRect(bx + 3, by + 3, cell - 6, cell - 6);
        }
      } else {
        // Placeholder - draw symbol representation
        const placeholderBlock = ALL_BLOCKS.find(b => b.name === items[i].name || b.sprite === items[i].sprite);

        const blockColors = [
          { r: 230, g: 50, b: 50 },   { r: 50, g: 100, b: 230 }, { r: 50, g: 190, b: 70 },
          { r: 230, g: 200, b: 30 },  { r: 255, g: 100, b: 180 }, { r: 180, g: 140, b: 255 },
          { r: 255, g: 100, b: 180 }, { r: 255, g: 130, b: 50 },  { r: 100, g: 200, b: 180 },
          { r: 255, g: 220, b: 80 },  { r: 180, g: 50, b: 200 },  { r: 80, g: 80, b: 80 },
          { r: 100, g: 200, b: 255 }, { r: 140, g: 60, b: 180 },  { r: 200, g: 160, b: 100 },
          { r: 60, g: 60, b: 60 },   { r: 130, g: 200, b: 240 }, { r: 255, g: 80, b: 20 },
          { r: 240, g: 180, b: 80 },  { r: 70, g: 120, b: 200 },  { r: 140, g: 90, b: 50 },
          { r: 255, g: 150, b: 30 },  { r: 200, g: 60, b: 60 },   { r: 60, g: 100, b: 200 },
          { r: 60, g: 180, b: 80 },   { r: 200, g: 180, b: 40 },  { r: 80, g: 80, b: 90 },
          { r: 160, g: 50, b: 120 },  { r: 100, g: 100, b: 110 }, { r: 120, g: 120, b: 140 },
          { r: 140, g: 140, b: 160 }, { r: 160, g: 140, b: 220 }
        ];

        const color = placeholderBlock ? (blockColors[placeholderBlock.id] || { r: 100, g: 100, b: 100 }) : { r: 100, g: 100, b: 100 };

        ctx.fillStyle = `rgb(${color.r},${color.g},${color.b})`;
        ctx.beginPath();
        roundRect(ctx, bx + 6, by + 6, cell - 12, cell - 12, 4);
        ctx.fill();

        // Cross pattern for missing
        ctx.strokeStyle = 'rgba(0,0,0,0.3)';
        ctx.lineWidth = 2;
        ctx.beginPath();
        ctx.moveTo(bx + 8, by + 8);
        ctx.lineTo(bx + cell - 8, by + cell - 8);
        ctx.moveTo(bx + cell - 8, by + 8);
        ctx.lineTo(bx + 8, by + cell - 8);
        ctx.stroke();

        if (placeholderBlock) {
          const g = placeholderBlock.gimmick;
          ctx.save();
          ctx.translate(bx + cell/2, by + cell/2);
          ctx.globalAlpha = 0.5;
          ctx.strokeStyle = 'rgba(255,255,255,0.6)';
          ctx.lineWidth = 2;
          if (g === 'shield') {
            ctx.beginPath();
            ctx.moveTo(0, -14); ctx.lineTo(11, -8); ctx.lineTo(11, 3);
            ctx.lineTo(0, 12); ctx.lineTo(-11, 3); ctx.lineTo(-11, -8);
            ctx.closePath(); ctx.stroke();
          } else if (g === 'fire') {
            ctx.beginPath();
            ctx.moveTo(0, -12); ctx.bezierCurveTo(-6, -4, -10, 0, -4, 6);
            ctx.bezierCurveTo(0, 10, 6, 4, 4, 10);
            ctx.stroke();
          } else if (g === 'debuff') {
            ctx.beginPath();
            ctx.arc(0, 0, 10, 0, Math.PI * 2); ctx.stroke();
            ctx.beginPath(); ctx.moveTo(-5, -2); ctx.lineTo(5, 2);
            ctx.moveTo(-5, 2); ctx.lineTo(5, -2); ctx.stroke();
          }
          ctx.restore();
        }

        // Missing badge
        ctx.fillStyle = 'rgba(200,50,50,0.7)';
        ctx.font = '7px Arial';
        ctx.textAlign = 'center';
        ctx.fillText('NO SPRITE', bx + cell/2, by + cell/2 + 3);
        ctx.textAlign = 'left';
      }

      // Label
      const label = items[i].name || items[i].sprite.replace('.png', '').replace('block_', '').replace(/_/g, ' ');
      ctx.fillStyle = '#b0b0c8';
      ctx.font = '9px Arial';
      ctx.textAlign = 'center';
      ctx.fillText(label.length > 14 ? label.substring(0, 13) : label, bx + cell/2, by + cell + 12);
      ctx.textAlign = 'left';
    }

    y += rows * (cell + labelH + 4) + secGap;
  }

  // Title banner
  ctx.fillStyle = '#1c1c30';
  ctx.beginPath();
  roundRect(ctx, padX - 4, 8, cols * colW + 8, 40, 6);
  ctx.fill();

  ctx.fillStyle = 'rgba(220, 220, 240, 0.85)';
  ctx.font = 'bold 18px Arial';
  ctx.textAlign = 'center';
  ctx.fillText('OG Spirit Stones â€” Complete Block Type Atlas (32 Types + Gimmick Overlays)', totalW / 2, 35);
  ctx.textAlign = 'left';

  // Bottom info
  ctx.fillStyle = 'rgba(150,150,170,0.5)';
  ctx.font = '9px Arial';
  ctx.textAlign = 'center';
  ctx.fillText('All 32 block types from IDA _NAME_SPR_BLOCK_ table. Red X = sprite in different sheet / unresolved. Press S to save.', totalW/2, totalH - 8);
  ctx.textAlign = 'left';

  // Save
  const outPath = path.join(PROJECT, 'ref', 'assets', 'og_block_atlas_all_types.png');
  const buf = canvas.toBuffer('image/png');
  fs.writeFileSync(outPath, buf);
  console.log(`Saved: ${outPath}`);
  console.log(`Size: ${canvas.width} x ${canvas.height} (${buf.length} bytes)`);
  console.log(`Sections: ${sections.length}`);
  console.log(`Actual sprites shown: ${countFound(ALL_BLOCKS, blockRects)}`);
  console.log(`Placeholder/missing: ${countMissing(ALL_BLOCKS, blockRects)}`);
  console.log(`Gimmick crops: ${Object.keys(gimmickImages).length}`);
  console.log(`Power/ice variants: ${POWER_VARIANTS.filter(v => blockRects[v.sprite]).length}/${POWER_VARIANTS.length}`);
  console.log(`Ring select sprites: ${RING_SPRITES.filter(s => blockRects[s]).length}/${RING_SPRITES.length}`);
}

function roundRect(ctx, x, y, w, h, r) {
  ctx.moveTo(x + r, y);
  ctx.arcTo(x + w, y, x + w, y + h, r);
  ctx.arcTo(x + w, y + h, x, y + h, r);
  ctx.arcTo(x, y + h, x, y, r);
  ctx.arcTo(x, y, x + w, y, r);
  ctx.closePath();
}

function countFound(blocks, rects) {
  return blocks.filter(b => b.sprite && rects[b.sprite]).length;
}

function countMissing(blocks, rects) {
  return blocks.filter(b => !b.sprite || !rects[b.sprite]).length;
}

main().catch(e => console.error(e));
