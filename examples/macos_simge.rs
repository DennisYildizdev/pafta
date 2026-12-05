//! macOS paketi için simgeyi TGA dosyaları olarak yazar (`scripts/macos-dmg.sh` kullanır):
//! `cargo run --example macos_simge -- klasor`
//! Dosyalar `iconutil`'in beklediği `icon_16x16.tga`, `icon_16x16@2x.tga`… adlarıyla çıkar.

#[path = "../src/icon.rs"]
mod icon;

fn main() {
    let dir = std::path::PathBuf::from(std::env::args().nth(1).expect("klasör verilmedi"));
    std::fs::create_dir_all(&dir).expect("klasör açılamadı");
    for base in [16u32, 32, 128, 256, 512] {
        for (scale, suffix) in [(1, ""), (2, "@2x")] {
            let size = base * scale;
            let path = dir.join(format!("icon_{base}x{base}{suffix}.tga"));
            std::fs::write(&path, tga(size)).expect("simge yazılamadı");
        }
    }
}

/// Sıkıştırmasız 32 bit TGA, üst satırdan başlayarak (BGRA).
fn tga(size: u32) -> Vec<u8> {
    let rgba = icon::rgba(size);
    let s = (size as u16).to_le_bytes();
    let mut out = vec![0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, s[0], s[1], s[0], s[1], 32, 0x28];
    for p in rgba.chunks_exact(4) {
        out.extend_from_slice(&[p[2], p[1], p[0], p[3]]);
    }
    out
}
