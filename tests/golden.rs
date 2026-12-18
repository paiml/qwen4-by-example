//! Integration test verifying exact stdout parity and bijection between
//! `examples/ch*.rs` and `tests/golden/*.stdout` using prebuilt example binaries.

use std::collections::BTreeMap;
use std::env;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

fn manifest_dir() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR"))
}

fn examples_bin_dir() -> Result<PathBuf, String> {
    let exe = env::current_exe().map_err(|e| format!("current_exe failed: {e}"))?;
    let profile_dir = exe
        .parent()
        .and_then(Path::parent)
        .ok_or_else(|| format!("cannot derive profile dir from {}", exe.display()))?;
    Ok(profile_dir.join("examples"))
}

fn collect_examples(manifest: &Path) -> Result<BTreeMap<String, String>, String> {
    let dir = manifest.join("examples");
    let entries =
        fs::read_dir(&dir).map_err(|e| format!("failed to read {}: {e}", dir.display()))?;
    let mut map = BTreeMap::new();
    for entry in entries {
        let entry = entry.map_err(|e| format!("read_dir entry error: {e}"))?;
        let path = entry.path();
        if path.extension().and_then(|s| s.to_str()) != Some("rs") {
            continue;
        }
        let Some(stem) = path.file_stem().and_then(|s| s.to_str()) else {
            continue;
        };
        if !stem.starts_with("ch") {
            continue;
        }
        let ch = stem
            .split('_')
            .next()
            .ok_or_else(|| format!("invalid example name: {stem}"))?
            .to_string();
        if map.insert(ch.clone(), stem.to_string()).is_some() {
            return Err(format!("duplicate chapter prefix in examples/: {ch}"));
        }
    }
    if map.is_empty() {
        return Err(format!(
            "anti-vacuity: zero examples/ch*.rs found in {}",
            dir.display()
        ));
    }
    Ok(map)
}

fn collect_goldens(golden_dir: &Path) -> Result<BTreeMap<String, PathBuf>, String> {
    let entries = fs::read_dir(golden_dir)
        .map_err(|e| format!("failed to read golden dir {}: {e}", golden_dir.display()))?;
    let mut map = BTreeMap::new();
    for entry in entries {
        let entry = entry.map_err(|e| format!("read_dir entry error: {e}"))?;
        let path = entry.path();
        if path.extension().and_then(|s| s.to_str()) != Some("stdout") {
            continue;
        }
        let Some(stem) = path.file_stem().and_then(|s| s.to_str()) else {
            continue;
        };
        map.insert(stem.to_string(), path);
    }
    if map.is_empty() {
        return Err(format!(
            "anti-vacuity: zero *.stdout files found in {}",
            golden_dir.display()
        ));
    }
    Ok(map)
}

fn verify_goldens(manifest: &Path, bin_dir: &Path, golden_dir: &Path) -> Result<usize, String> {
    let examples = collect_examples(manifest)?;
    let goldens = collect_goldens(golden_dir)?;

    let missing_goldens: Vec<&String> = examples
        .keys()
        .filter(|ch| !goldens.contains_key(*ch))
        .collect();
    if !missing_goldens.is_empty() {
        return Err(format!(
            "bijection violation: examples without golden stdout: {missing_goldens:?}"
        ));
    }

    let orphan_goldens: Vec<&String> = goldens
        .keys()
        .filter(|ch| !examples.contains_key(*ch))
        .collect();
    if !orphan_goldens.is_empty() {
        return Err(format!(
            "bijection violation: orphan golden files without example: {orphan_goldens:?}"
        ));
    }

    let mut checked = 0usize;
    for (ch, example_name) in &examples {
        let bin_path = bin_dir.join(format!("{example_name}{}", env::consts::EXE_SUFFIX));
        if !bin_path.is_file() {
            return Err(format!(
                "prebuilt example binary missing at {} (run `cargo build --examples` first)",
                bin_path.display()
            ));
        }
        let output = Command::new(&bin_path)
            .output()
            .map_err(|e| format!("failed to execute {}: {e}", bin_path.display()))?;
        if !output.status.success() {
            let stderr = String::from_utf8_lossy(&output.stderr);
            return Err(format!(
                "example {example_name} exited with {}: {stderr}",
                output.status
            ));
        }
        let golden_path = &goldens[ch];
        let expected = fs::read(golden_path)
            .map_err(|e| format!("failed to read {}: {e}", golden_path.display()))?;
        if output.stdout != expected {
            return Err(format!(
                "golden mismatch for {ch} ({example_name}): expected {} bytes from {}, got {} bytes",
                expected.len(),
                golden_path.display(),
                output.stdout.len()
            ));
        }
        checked += 1;
    }

    Ok(checked)
}

#[test]
fn all_examples_match_golden_stdout_with_bijection() {
    let manifest = manifest_dir();
    let bin_dir = examples_bin_dir().expect("derive prebuilt examples dir");
    let golden_dir =
        env::var_os("GOLDEN_DIR").map_or_else(|| manifest.join("tests/golden"), PathBuf::from);

    let checked = verify_goldens(&manifest, &bin_dir, &golden_dir)
        .expect("golden stdout verification failed");
    assert!(
        checked >= 9,
        "expected at least 9 chapter examples, checked {checked}"
    );
}

#[test]
fn golden_verifier_detects_one_byte_mutation_in_tempdir() {
    let manifest = manifest_dir();
    let bin_dir = examples_bin_dir().expect("derive prebuilt examples dir");
    let src_golden = manifest.join("tests/golden");

    let tmp_root = env::temp_dir().join(format!("q4be-golden-falsify-{}", std::process::id()));
    let _ = fs::remove_dir_all(&tmp_root);
    fs::create_dir_all(&tmp_root).expect("create falsifier tempdir");

    for entry in fs::read_dir(&src_golden).expect("read tests/golden") {
        let entry = entry.expect("dir entry");
        let path = entry.path();
        if path.is_file() {
            let dest = tmp_root.join(entry.file_name());
            fs::copy(&path, &dest).expect("copy golden file");
        }
    }

    let target = tmp_root.join("ch01.stdout");
    let mut bytes = fs::read(&target).expect("read copied ch01.stdout");
    assert!(!bytes.is_empty(), "ch01.stdout must be non-empty");
    bytes[0] ^= 0x01;
    fs::write(&target, &bytes).expect("write mutated ch01.stdout");

    let result = verify_goldens(&manifest, &bin_dir, &tmp_root);
    let _ = fs::remove_dir_all(&tmp_root);

    let err = result.expect_err("1-byte mutation in ch01.stdout MUST fail verification");
    assert!(
        err.contains("ch01"),
        "expected error mentioning ch01, got: {err}"
    );
}
