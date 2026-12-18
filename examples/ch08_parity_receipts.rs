//! Chapter 08: Cross-Backend & Oracle Parity Receipts.
//!
//! Demonstrates per-layer cosine/L-inf parity, logit KL divergence, top-1 match,
//! and deterministic `MoE` top-k routing in `aprender-serve` (`realizar::qwen4_parity`).

use realizar::qwen4_parity::{
    compute_layer_parity, kl_divergence_logits, route_top_k, top1_matches, TieBreakOrder,
    QWEN4_Q4_K_M_VS_ORACLE, QWEN4_Q8_0_VS_ORACLE,
};

fn main() {
    // ANCHOR: parity_receipts
    let reference = [1.0_f32, 2.5, -0.5, 4.0, 0.25, -1.25];
    let candidate = [1.001_f32, 2.498, -0.501, 4.002, 0.251, -1.249];

    let metrics = compute_layer_parity(&reference, &candidate).expect("parity metrics");
    assert!(metrics.cosine >= QWEN4_Q8_0_VS_ORACLE.min_cosine);
    assert!(metrics.cosine >= QWEN4_Q4_K_M_VS_ORACLE.min_cosine);

    let ref_logits = [0.2_f32, 1.5, 19.26, -0.4, 2.1];
    let cand_logits = [0.19_f32, 1.48, 19.31, -0.41, 2.09];
    assert!(top1_matches(&ref_logits, &cand_logits).expect("top1"));
    let kl = kl_divergence_logits(&ref_logits, &cand_logits).expect("kl");
    assert!(kl < 1e-3);

    // Deterministic top-2 MoE routing with explicit tie-break order
    let router_logits = [0.1_f32, 2.5, 1.8, 2.5, -0.3];
    let routed = route_top_k(&router_logits, 2, true, TieBreakOrder::LowestIndex)
        .expect("deterministic top-k routing");
    assert_eq!(routed.len(), 2);
    assert_eq!(routed[0].0, 1);
    assert_eq!(routed[1].0, 3);

    println!("q8_0_min_cosine={:.4}", QWEN4_Q8_0_VS_ORACLE.min_cosine);
    println!("q4_k_m_min_cosine={:.4}", QWEN4_Q4_K_M_VS_ORACLE.min_cosine);
    println!("sample_top1_match=true");
    println!("routed_experts=[{}, {}]", routed[0].0, routed[1].0);
    // ANCHOR_END: parity_receipts
}
