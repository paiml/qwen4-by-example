//! Emits `CONTRACT_*_PRE` and `CONTRACT_*_POST` env vars from `contracts/*.yaml`.

use std::fs;
use std::path::Path;

fn main() {
    let contract_path = Path::new("contracts/qwen4-by-example-v1.yaml");
    println!("cargo:rerun-if-changed=contracts/qwen4-by-example-v1.yaml");
    let content = fs::read_to_string(contract_path)
        .expect("missing required contract: contracts/qwen4-by-example-v1.yaml");

    let mut pre_count: usize = 0;
    let mut post_count: usize = 0;
    let mut section = "";
    for line in content.lines() {
        let trimmed = line.trim();
        if trimmed == "preconditions:" {
            section = "pre";
        } else if trimmed == "postconditions:" {
            section = "post";
        } else if !line.starts_with(' ') && trimmed.ends_with(':') {
            section = "";
        } else if trimmed.starts_with("- ") {
            if section == "pre" {
                println!(
                    "cargo:rustc-env=CONTRACT_QWEN4_BY_EXAMPLE_V1_PRE_{pre_count}={}",
                    trimmed.trim_start_matches("- ").trim_matches('"')
                );
                pre_count += 1;
            } else if section == "post" {
                println!(
                    "cargo:rustc-env=CONTRACT_QWEN4_BY_EXAMPLE_V1_POST_{post_count}={}",
                    trimmed.trim_start_matches("- ").trim_matches('"')
                );
                post_count += 1;
            }
        }
    }
    println!("cargo:rustc-env=CONTRACT_QWEN4_BY_EXAMPLE_V1_PRE_COUNT={pre_count}");
    println!("cargo:rustc-env=CONTRACT_QWEN4_BY_EXAMPLE_V1_POST_COUNT={post_count}");
}
