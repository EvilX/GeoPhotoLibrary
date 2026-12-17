//! Зависимости Cargo для Flatpak (`packaging/flatpak/cargo-sources.json`) совпадают
//! с `Cargo.lock`: Flathub собирает без сети, и устаревший файл ломает сборку только там.
//! Пересоздать: `packaging/flatpak/update-cargo-sources.sh`.
use std::collections::BTreeSet;

#[test]
fn cargo_sources_match_lock() {
    let root = env!("CARGO_MANIFEST_DIR");
    let lock: toml::Table = std::fs::read_to_string(format!("{root}/Cargo.lock")).unwrap().parse().unwrap();
    let locked: BTreeSet<String> = lock["package"]
        .as_array()
        .unwrap()
        .iter()
        .filter_map(|p| p.get("checksum")?.as_str().map(str::to_owned))
        .collect();
    let json = std::fs::read(format!("{root}/packaging/flatpak/cargo-sources.json")).unwrap();
    let sources: Vec<serde_json::Value> = serde_json::from_slice(&json).unwrap();
    let vendored: BTreeSet<String> = sources
        .iter()
        .filter(|s| s["type"] == "archive")
        .filter_map(|s| s["sha256"].as_str().map(str::to_owned))
        .collect();
    assert_eq!(locked, vendored, "cargo-sources.json устарел — запустите packaging/flatpak/update-cargo-sources.sh");
}
