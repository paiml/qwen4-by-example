//! Chapter 05: Release QA Gates & Fail-Closed Refusals.
//!
//! Demonstrates Qwen4 tensor classification and MTP refusal gates in
//! `aprender-serve` (`realizar::qwen4_exp`).

use realizar::qwen4_exp::{check_mtp_tensors, classify_tensor, TensorFamily, MTP_REFUSAL_ID};

fn main() {
    // ANCHOR: fail_closed_gates
    let tensor_names = [
        "model.language_model.embed_tokens.weight",
        "model.language_model.hyper_connection_mixer.weight",
        "model.language_model.layers.0.linear_attn.in_proj_qkv.weight",
        "model.language_model.layers.3.self_attn.q_proj.weight",
        "lm_head.weight",
    ];

    for name in tensor_names {
        let fam = classify_tensor(name).expect("known Qwen4 tensor family");
        println!("{name} -> {fam:?}");
    }

    // Standard inference tensors pass the MTP gate
    assert!(check_mtp_tensors(tensor_names).is_ok());

    // MTP head tensors fail closed with an explicit refusal ID
    let with_mtp = [
        "model.language_model.embed_tokens.weight",
        "mtp.layers.0.mlp.gate_proj.weight",
    ];
    let err = check_mtp_tensors(with_mtp).expect_err("MTP tensors must fail closed");
    assert!(err.contains(MTP_REFUSAL_ID));

    assert_eq!(
        classify_tensor("model.language_model.embed_tokens.weight"),
        Some(TensorFamily::Embedding)
    );
    println!("mtp_gate_refusal_id={MTP_REFUSAL_ID}");
    // ANCHOR_END: fail_closed_gates
}
