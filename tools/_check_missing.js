const j = require('../ref/assets/block_reconstructed_parsed.json');

// All the sprite names (block_* ones)
const names = new Set(j.sprites.map(s => s.sprite_name));

const wanted = [
  'block_red.png', 'block_blue.png', 'block_green.png', 'block_yellow.png', 'block_rainbow.png',
  'block_sword.png', 'block_potion.png', 'block_bomb.png', 'block_arrow.png',
  'block_holywater.png', 'block_devil0.png', 'block_x.png', 'block_blackhole_lightning_0.png',
  'block_devilholywater.png', 'block_hammer.png',
  'block_skull.png', 'block_bubble.png', 'block_ignition0.png', 'block_brush.png',
  'shield_block.png', 'block_wood.png', 'powerup_fire_block1.png', 'debuff_block1.png',
  'block_fa_r.png', 'block_fa_b.png', 'block_fa_g.png', 'block_fa_y.png',
  'block_canon_base.png', 'block_anchor1.png', 'block_anchor2.png', 'block_ghost.png',
  'block_smog.png'
];

console.log('=== Wanted vs Found ===');
wanted.forEach(w => {
  const found = names.has(w);
  console.log(`${found ? 'OK' : 'MISS'} ${w}`);
});

// Check for shield/fire/debuff under different names
console.log('\n=== Looking for shield/fire/debuff variants ===');
j.sprites.forEach(s => {
  if (s.sprite_name.includes('shield') || s.sprite_name.includes('fire') || s.sprite_name.includes('debuff') || s.sprite_name.includes('power')) {
    console.log(`  ${s.sprite_name} -> tex=${s.source_texture} rect=(${s.rect.x},${s.rect.y},${s.rect.w},${s.rect.h})`);
  }
});
