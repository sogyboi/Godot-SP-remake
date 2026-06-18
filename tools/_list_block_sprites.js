const j = require('../ref/assets/block_reconstructed_parsed.json');
const names = j.sprites.map(s => s.sprite_name).filter(n => n.startsWith('block_'));
console.log('Total block_ sprites:', names.length);
names.forEach(n => console.log(n));
