//! Canonical Qwen4-35B-A3B geometry, capacity planning, and receipt-verification helpers
//! for the `qwen4-by-example` handbook (built with `paiml/aprender`).

/// Canonical Qwen4-35B-A3B architectural dimensions (`40L = 10 x (3 GDN + 1 QSA)`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Qwen4Geometry {
    /// Total transformer layers (`40`).
    pub num_hidden_layers: usize,
    /// Full quadratic self-attention interval (`4` => 3 GDN + 1 QSA).
    pub full_attention_interval: usize,
    /// Model hidden width (`2048`).
    pub hidden_size: usize,
    /// Untied vocabulary size (`248_320`).
    pub vocab_size: usize,
    /// Hyper-Connections residual stream count (`4`).
    pub hc_streams: usize,
    /// Total routed `MoE` experts per layer (`256`).
    pub num_experts: usize,
    /// Active routed experts per token (`8`).
    pub top_k: usize,
    /// Per-Layer Embedding (PLE) table bytes in `Q8_0` (`21_760_487_424`).
    pub ple_q8_bytes: u64,
    /// Maximum supported context window (`32_768`).
    pub max_context: usize,
}

impl Qwen4Geometry {
    /// Verified Qwen4-35B-A3B profile matching `aprender-serve::qwen4_exp::Qwen4Variant::A3b35b`.
    #[must_use]
    pub const fn a3b_35b() -> Self {
        Self {
            num_hidden_layers: 40,
            full_attention_interval: 4,
            hidden_size: 2048,
            vocab_size: 248_320,
            hc_streams: 4,
            num_experts: 256,
            top_k: 8,
            ple_q8_bytes: 21_760_487_424,
            max_context: 32_768,
        }
    }

    /// Number of Quadratic Self-Attention (QSA) layers (`10` for Qwen4-35B-A3B).
    #[must_use]
    pub const fn qsa_layers(&self) -> usize {
        self.num_hidden_layers / self.full_attention_interval
    }

    /// Number of Gated `DeltaNet` (GDN) recurrent layers (`30` for Qwen4-35B-A3B).
    #[must_use]
    pub const fn gdn_layers(&self) -> usize {
        self.num_hidden_layers - self.qsa_layers()
    }

    /// Fail-closed context window check matching `QWEN4-CTX-REFUSED`.
    ///
    /// # Errors
    /// Returns an error if `requested == 0` or `requested > self.max_context`.
    pub fn check_context(&self, requested: usize) -> Result<(), &'static str> {
        if requested == 0 || requested > self.max_context {
            return Err("QWEN4-CTX-REFUSED");
        }
        Ok(())
    }

    /// Fail-closed hardware memory budget check for a given weight footprint and ceiling.
    ///
    /// # Errors
    /// Returns an error if `weight_bytes + kv_and_scratch_bytes > ceiling_bytes`.
    pub fn check_memory_budget(
        weight_bytes: u64,
        kv_and_scratch_bytes: u64,
        ceiling_bytes: u64,
    ) -> Result<u64, &'static str> {
        let total = weight_bytes
            .checked_add(kv_and_scratch_bytes)
            .ok_or("BUDGET-OVERFLOW")?;
        if total > ceiling_bytes {
            return Err("BUDGET-EXCEEDED");
        }
        Ok(ceiling_bytes - total)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn qwen4_a3b_35b_layer_split_is_30_gdn_and_10_qsa() {
        let g = Qwen4Geometry::a3b_35b();
        assert_eq!(g.num_hidden_layers, 40);
        assert_eq!(g.gdn_layers(), 30);
        assert_eq!(g.qsa_layers(), 10);
        assert_eq!(g.hc_streams, 4);
        assert_eq!(g.num_experts, 256);
        assert_eq!(g.top_k, 8);
        assert_eq!(g.vocab_size, 248_320);
        assert_eq!(g.ple_q8_bytes, 21_760_487_424);
    }

    #[test]
    fn context_check_enforces_bounds() {
        let g = Qwen4Geometry::a3b_35b();
        assert_eq!(g.check_context(1), Ok(()));
        assert_eq!(g.check_context(32_768), Ok(()));
        assert_eq!(g.check_context(0), Err("QWEN4-CTX-REFUSED"));
        assert_eq!(g.check_context(32_769), Err("QWEN4-CTX-REFUSED"));
    }

    #[test]
    fn memory_budget_accepts_gb10_and_refuses_constrained_tiers() {
        let gb10_uma: u64 = 128 * 1024 * 1024 * 1024;
        let jetson_8g: u64 = 8 * 1024 * 1024 * 1024;
        let qwen4_ud_q4km: u64 = 42 * 1024 * 1024 * 1024;
        let kv_scratch: u64 = 4 * 1024 * 1024 * 1024;

        let headroom = Qwen4Geometry::check_memory_budget(qwen4_ud_q4km, kv_scratch, gb10_uma);
        assert_eq!(headroom, Ok(gb10_uma - qwen4_ud_q4km - kv_scratch));
        assert_eq!(
            Qwen4Geometry::check_memory_budget(qwen4_ud_q4km, kv_scratch, jetson_8g),
            Err("BUDGET-EXCEEDED")
        );
        assert_eq!(
            Qwen4Geometry::check_memory_budget(u64::MAX, 1, gb10_uma),
            Err("BUDGET-OVERFLOW")
        );
    }
}
