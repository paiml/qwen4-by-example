//! Chapter 14: `QLoRA` Planning, Merging & Device-Honesty Receipt Gates.

use entrenar::transformer::qwen4_receipt::{
    evaluate_receipt_gates, DeviceVsCpuMetrics, Qwen4BlockReceipt,
};
use std::collections::BTreeMap;

fn main() {
    // ANCHOR: qlora_receipt
    let mut launches = BTreeMap::new();
    launches.insert("q4k_gemv".to_string(), 16);

    let valid_cpu = Qwen4BlockReceipt {
        git_sha: "0c936fc7ed".to_string(),
        host: "laptop-cpu".to_string(),
        arch: "x86_64".to_string(),
        device: "cpu".to_string(),
        g9_acceptance: false,
        layers: vec![0, 3],
        seq: 16,
        cuda_matmul_calls: 0,
        cpu_matmul_calls: 32,
        cuda_matmul_disabled: false,
        jit_compiles_after_prewarm: 0,
        launch_total: 0,
        launches_by_kernel: BTreeMap::new(),
        launches_expected: BTreeMap::new(),
        bitwise_identical_to_cpu: true,
        loss: 1.42,
        grad_norm_total: 0.85,
        nonzero_grad_params: 128,
        device_vs_cpu: DeviceVsCpuMetrics {
            fwd_max_abs: 0.0,
            grad_cos_min: 1.0,
        },
    };
    assert!(evaluate_receipt_gates(&valid_cpu).is_ok());

    // Dishonest CUDA receipt (claiming g9_acceptance with cuda_matmul_disabled=true) fails closed
    let mut dishonest = valid_cpu;
    dishonest.device = "cuda".to_string();
    dishonest.g9_acceptance = true;
    dishonest.cuda_matmul_disabled = true;
    dishonest.launches_by_kernel = launches;
    let err = evaluate_receipt_gates(&dishonest).expect_err("dishonest receipt must fail closed");

    println!("valid_cpu_receipt=PASS");
    println!("dishonest_cuda_refusal_exit={} reason={}", err.0, err.1);
    // ANCHOR_END: qlora_receipt
}
