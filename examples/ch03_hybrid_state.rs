//! Chapter 03: Hybrid Request State (`GDN` Recurrent + `QSA` KV Cache).
//!
//! Demonstrates per-request state allocation and token advancement for Qwen4's
//! 3:1 `GDN` + `QSA` hybrid layer layout using `aprender-serve` (`realizar`).

use realizar::qwen4_p1_state::{LayerStateKind, Qwen4RequestState, Qwen4StateShape};

fn main() {
    // ANCHOR: hybrid_state
    // Tiny 4-layer hybrid block: 3 GDN recurrent layers + 1 QSA attention layer
    let shape = Qwen4StateShape {
        layer_kinds: vec![
            LayerStateKind::Gdn,
            LayerStateKind::Gdn,
            LayerStateKind::Gdn,
            LayerStateKind::Qsa,
        ],
        max_ctx: 64,
        gdn_num_v_heads: 4,
        gdn_key_dim: 8,
        gdn_val_dim: 8,
        gdn_conv_dim: 16,
        gdn_conv_kernel: 4,
        qsa_num_kv_heads: 2,
        qsa_head_dim: 8,
        hc_streams: 4,
        hidden_dim: 16,
        ngram_config: None,
        ple_conv_kernel: 1,
        ple_conv_dilation: 1,
        ple_dim: 8,
    };

    let mut state = Qwen4RequestState::new(shape).expect("valid hybrid state shape");
    assert_eq!(state.position(), 0);

    // Advance 3 tokens and append K/V to the QSA layer (layer 3)
    let k = vec![0.25_f32; 2 * 8];
    let v = vec![0.50_f32; 2 * 8];
    for tok in [101_i64, 202, 303] {
        let pos = state.advance_token(tok).expect("advance token");
        let kv_slot = state
            .qsa_mut(3)
            .expect("layer 3 is QSA")
            .append(&k, &v)
            .expect("append KV");
        assert_eq!(pos, kv_slot);
    }

    assert_eq!(state.position(), 3);
    assert!(state.gdn_mut(0).is_ok());
    assert!(state.gdn_mut(3).is_err()); // layer 3 is QSA, not GDN
    assert_eq!(state.hc_residual().len(), 4 * 16);

    println!("layers=4 (3 GDN + 1 QSA)");
    println!("tokens_advanced={}", state.position());
    println!("qsa_kv_len={}", state.qsa_mut(3).expect("qsa").len());
    println!("hc_residual_elems={}", state.hc_residual().len());
    // ANCHOR_END: hybrid_state
}
