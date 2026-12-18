//! Chapter 11: Inference Hardware Tiers & Honest Fail-Closed Memory Budgets.

use entrenar::transformer::qwen4_fixture::qwen4_fixture_vram_budget_bytes;
use qwen4_by_example::Qwen4Geometry;

fn main() {
    // ANCHOR: hardware_budgets
    const GIB: u64 = 1024 * 1024 * 1024;
    let ud_q4km_weights: u64 = 33 * GIB; // gx10 verified 2-shard UD-Q4_K_M footprint
    let kv_and_scratch: u64 = 4 * GIB;

    let tiers = [
        ("gx10_gb10_128g_uma", 128 * GIB),
        ("jetson_orin_nano_8g", 8 * GIB),
        ("wasm32_browser_4g", 4 * GIB),
    ];

    for (name, ceiling) in tiers {
        match Qwen4Geometry::check_memory_budget(ud_q4km_weights, kv_and_scratch, ceiling) {
            Ok(headroom) => println!("{name}=FIT headroom_gib={}", headroom / GIB),
            Err(code) => println!("{name}=REFUSED code={code}"),
        }
    }

    // Tiny synthetic Qwen4 fixture fits easily inside WASM / CI memory budgets
    let fixture_bytes = qwen4_fixture_vram_budget_bytes(64);
    assert!(fixture_bytes < 64 * 1024 * 1024);
    println!("synthetic_fixture_ctx64_bytes={fixture_bytes}");
    // ANCHOR_END: hardware_budgets
}
