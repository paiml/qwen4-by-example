//! Chapter 09: Format Ecosystem (`GGUF`, `APR`, `SafeTensors`) & Multi-Shard Layout.

use qwen4_by_example::Qwen4Geometry;
use realizar::qwen4_exp::{Qwen4Variant, PLE_LAYER_IDS};

fn main() {
    // ANCHOR: formats_and_shards
    let a3b = Qwen4Variant::A3b35b;
    let preview = Qwen4Variant::FlashNextPreview;
    let geom = Qwen4Geometry::a3b_35b();

    // Compare canonical 35B-A3B vs preview checkpoint shapes
    assert_eq!(a3b.expected("num_hidden_layers"), Some(40));
    assert_eq!(preview.expected("num_hidden_layers"), Some(48));
    assert_eq!(a3b.expected("vocab_size"), Some(248_320));
    assert_eq!(a3b.expected("ngram_vocab_size_base"), Some(10_000_000));
    assert_eq!(PLE_LAYER_IDS, [2]);

    // PLE table accounts for ~21.76 GB in Q8_0 across 160,003,584 rows (width 128)
    let ple_gb = geom.ple_q8_bytes / 1_000_000_000;
    assert_eq!(ple_gb, 21);

    println!(
        "a3b_layers={}",
        a3b.expected("num_hidden_layers").unwrap_or(0)
    );
    println!(
        "preview_layers={}",
        preview.expected("num_hidden_layers").unwrap_or(0)
    );
    println!(
        "ple_hf_layer={} ple_gguf_blk={}",
        PLE_LAYER_IDS[0],
        PLE_LAYER_IDS[0] - 1
    );
    println!("ple_q8_bytes={}", geom.ple_q8_bytes);
    // ANCHOR_END: formats_and_shards
}
