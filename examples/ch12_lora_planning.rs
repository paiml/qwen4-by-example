//! Chapter 12: LoRA Target Presets & Memory Budget Planning for Qwen4-35B-A3B.

use entrenar::lora::{qwen4_compare_adapter_sizes, Qwen4ModelSpec, Qwen4TargetPreset};
use entrenar_lora::qwen4_lora::{plan_qwen4_lora_budget_lower_bound, Qwen4LoraConfig};

fn main() {
    // ANCHOR: lora_planning
    let spec = Qwen4ModelSpec::a3b_35b();
    let preset = Qwen4TargetPreset::from_name(Qwen4TargetPreset::NAME).expect("preset");
    assert_eq!(Qwen4TargetPreset::NAME, "qwen4-attn-shared");

    // Compare attention+shared-expert LoRA vs adapting all 256 routed experts
    let cmp = qwen4_compare_adapter_sizes(&spec, 16, 2).expect("adapter size comparison");
    assert!(cmp.routed_experts_params > cmp.attn_shared.total_params);

    // Compute exact GB10 128 GB UMA memory budget lower bound with gradient checkpointing
    let cfg = Qwen4LoraConfig::qwen4_35b_a3b(16, 512, 1, true).expect("valid config");
    let budget = plan_qwen4_lora_budget_lower_bound(&cfg).expect("fits GB10 128 GB ceiling");
    assert!(budget.total_bytes <= cfg.ceiling_bytes);

    let _lora_cfg = preset.to_lora_config(16, 32.0);
    println!("preset={}", Qwen4TargetPreset::NAME);
    println!("attn_shared_params={}", cmp.attn_shared.total_params);
    println!("routed_experts_params={}", cmp.routed_experts_params);
    println!("planned_total_bytes={}", budget.total_bytes);
    // ANCHOR_END: lora_planning
}
