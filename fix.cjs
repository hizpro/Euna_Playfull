#!/usr/bin/env node
/**
 * fix_workmanager.cjs - Update workmanager ke versi kompatibel
 */
const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');

const PUBSPEC = path.resolve('pubspec.yaml');

console.log('\n🔧 Fixing workmanager dependency...\n');

if (!fs.existsSync(PUBSPEC)) {
  console.error('[x] pubspec.yaml tidak ditemukan!');
  process.exit(1);
}

let content = fs.readFileSync(PUBSPEC, 'utf-8');

// Cek versi workmanager saat ini
const match = content.match(/workmanager:\s*\^?([\d.]+)/);
if (!match) {
  console.error('[x] workmanager tidak ditemukan di pubspec.yaml');
  process.exit(1);
}

const currentVersion = match[1];
const targetVersion = '0.10.10'; // Versi terbaru yang kompatibel

console.log(`Versi saat ini: ${currentVersion}`);
console.log(`Target versi: ${targetVersion}\n`);

if (currentVersion === targetVersion) {
  console.log('[✓] Sudah versi terbaru, tidak perlu update.');
  process.exit(0);
}

// Ganti versi
content = content.replace(
  /workmanager:\s*\^?[\d.]+/,
  `workmanager: ^${targetVersion}`
);

fs.writeFileSync(PUBSPEC, content, 'utf-8');
console.log(`[✓] workmanager di-update ke ^${targetVersion}`);

// Jalankan pub get
console.log('\n[*] Menjalankan flutter pub get...');
try {
  execSync('flutter pub get', { stdio: 'inherit' });
  console.log('\n[✓] flutter pub get berhasil!');
  console.log('\n📝 Sekarang coba build lagi:');
  console.log('   flutter build apk --release\n');
} catch (e) {
  console.error('\n[x] flutter pub get gagal. Coba manual:');
  console.log('   flutter pub get');
  process.exit(1);
}