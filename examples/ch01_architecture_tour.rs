//! Chapter 01: Zero-Weight Qwen4-35B-A3B Architecture Tour & Seeded Fixture.
//!
//! Runs offline in <2s on any laptop CPU using `aprender-serve` (`realizar`)
//! and `aprender-train` (`entrenar`) pinned to the version in `APR_VERSION`.

use entrenar::transformer::qwen4_fixture::{
    build_seeded_qwen4_transformer, qwen4_fixture_weight_checksum, QWEN4_FIXTURE_DEFAULT_SEED,
};
use qwen4_by_example::Qwen4Geometry;
use realizar::qwen4_exp::{check_context, Qwen4Variant, MAX_CONTEXT, PLE_LAYER_IDS};

fn main() {
    // ANCHOR: architecture_tour
    let variant = Qwen4Variant::A3b35b;
    let geom = Qwen4Geometry::a3b_35b();

    assert_eq!(variant.expected("num_hidden_layers"), Some(40));
    assert_eq!(variant.expected("hidden_size"), Some(2048));
    assert_eq!(variant.expected("num_experts"), Some(256));
    assert_eq!(variant.expected("num_experts_per_tok"), Some(8));
    assert_eq!(MAX_CONTEXT, geom.max_context);
    assert_eq!(PLE_LAYER_IDS, [2]);

    // Fail-closed context window boundary check
    assert!(check_context(4096).is_ok());
    assert!(check_context(MAX_CONTEXT + 1).is_err());

    // Build deterministic tiny Qwen4 fixture (zero network, zero weight downloads)
    let model = build_seeded_qwen4_transformer(QWEN4_FIXTURE_DEFAULT_SEED);
    let checksum = qwen4_fixture_weight_checksum(&model);
    assert_ne!(checksum, 0);

    println!("variant={}", variant.name());
    println!(
        "layers={} ({} GDN + {} QSA)",
        geom.num_hidden_layers,
        geom.gdn_layers(),
        geom.qsa_layers()
    );
    println!(
        "moe={}/top-{} hc_streams={} ple_hf_layer={}",
        geom.num_experts, geom.top_k, geom.hc_streams, PLE_LAYER_IDS[0]
    );
    println!("max_context={MAX_CONTEXT}");
    println!("seeded_fixture_checksum=0x{checksum:016x}");
    // ANCHOR_END: architecture_tour
}
