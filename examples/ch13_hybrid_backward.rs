//! Chapter 13: Hybrid Block Forward & Backward (`LoRA` Linear Kernel Verification).

use entrenar_lora::qwen4_lora::{
    lora_linear_backward, lora_linear_forward, LoraLinearShape, LoraLinearTensors,
};

fn main() {
    // ANCHOR: hybrid_backward
    let shape = LoraLinearShape {
        batch: 2,
        in_dim: 4,
        out_dim: 3,
        rank: 2,
        alpha: 4.0,
    };

    let input = [1.0_f64, -0.5, 0.25, 0.75, -0.25, 0.5, 1.0, -0.75];
    let weight = [0.2_f64; 3 * 4];
    let lora_a = [0.1_f64; 2 * 4];
    let lora_b = [0.3_f64; 3 * 2];
    let tensors = LoraLinearTensors {
        x: &input,
        w: &weight,
        a: &lora_a,
        b: &lora_b,
    };

    let output = lora_linear_forward(shape, tensors).expect("LoRA forward");
    assert_eq!(output.len(), shape.batch * shape.out_dim);

    let grad_out = [1.0_f64; 2 * 3];
    let grads = lora_linear_backward(shape, tensors, &grad_out).expect("LoRA backward");
    assert_eq!(grads.dx.len(), input.len());
    assert_eq!(grads.da.len(), lora_a.len());
    assert_eq!(grads.db.len(), lora_b.len());
    assert!(grads.da.iter().all(|g| g.is_finite()));
    assert!(grads.db.iter().all(|g| g.is_finite()));

    println!(
        "batch={} in_dim={} out_dim={} rank={}",
        shape.batch, shape.in_dim, shape.out_dim, shape.rank
    );
    println!(
        "y_len={} dx_len={} da_len={} db_len={}",
        output.len(),
        grads.dx.len(),
        grads.da.len(),
        grads.db.len()
    );
    println!("all_grads_finite=true");
    // ANCHOR_END: hybrid_backward
}
