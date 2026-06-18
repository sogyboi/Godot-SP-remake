try {
  require('canvas');
  process.stdout.write('canvas OK');
} catch(e) {
  process.stdout.write('no canvas: ' + e.message.substring(0, 50));
}