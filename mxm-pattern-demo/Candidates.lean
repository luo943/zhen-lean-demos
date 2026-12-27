/- 本文件由 enumerate.py 自动生成，请勿手改 -/
import Std.Tactic.BVDecide

/-- 候选 R1_diag_lane0：对角阵 ⇒ per-channel 缩放（期望 pass） -/
theorem cand_R1_diag_lane0 (x0 x1 x2 x3 d0 d1 d2 d3 : BitVec 8) :
    d0 * x0 + 0 * x1 + 0 * x2 + 0 * x3 = d0 * x0 := by bv_decide
#print axioms cand_R1_diag_lane0

/-- 候选 R1_diag_lane1：对角阵 ⇒ per-channel 缩放（期望 pass） -/
theorem cand_R1_diag_lane1 (x0 x1 x2 x3 d0 d1 d2 d3 : BitVec 8) :
    0 * x0 + d1 * x1 + 0 * x2 + 0 * x3 = d1 * x1 := by bv_decide
#print axioms cand_R1_diag_lane1

/-- 候选 R1_diag_lane2：对角阵 ⇒ per-channel 缩放（期望 pass） -/
theorem cand_R1_diag_lane2 (x0 x1 x2 x3 d0 d1 d2 d3 : BitVec 8) :
    0 * x0 + 0 * x1 + d2 * x2 + 0 * x3 = d2 * x2 := by bv_decide
#print axioms cand_R1_diag_lane2

/-- 候选 R1_diag_lane3：对角阵 ⇒ per-channel 缩放（期望 pass） -/
theorem cand_R1_diag_lane3 (x0 x1 x2 x3 d0 d1 d2 d3 : BitVec 8) :
    0 * x0 + 0 * x1 + 0 * x2 + d3 * x3 = d3 * x3 := by bv_decide
#print axioms cand_R1_diag_lane3

/-- 候选 R2_ones_lane0：全 1 阵 ⇒ 跨 lane 求和（归约）（期望 pass） -/
theorem cand_R2_ones_lane0 (x0 x1 x2 x3 : BitVec 8) :
    1 * x0 + 1 * x1 + 1 * x2 + 1 * x3 = x0 + x1 + x2 + x3 := by bv_decide
#print axioms cand_R2_ones_lane0

/-- 候选 R2_ones_lane3：全 1 阵 ⇒ 跨 lane 求和（归约）（期望 pass） -/
theorem cand_R2_ones_lane3 (x0 x1 x2 x3 : BitVec 8) :
    1 * x0 + 1 * x1 + 1 * x2 + 1 * x3 = x0 + x1 + x2 + x3 := by bv_decide
#print axioms cand_R2_ones_lane3

/-- 候选 R3_bcast_uniform：行广播阵 ⇒ 所有 lane 输出同一标量（广播）（期望 pass） -/
theorem cand_R3_bcast_uniform (x0 x1 x2 x3 v0 v1 v2 v3 : BitVec 8) :
    v0 * x0 + v1 * x1 + v2 * x2 + v3 * x3 = v0 * x0 + v1 * x1 + v2 * x2 + v3 * x3 := by bv_decide
#print axioms cand_R3_bcast_uniform

/-- 候选 R4_ident_lane1：单位阵 ⇒ 恒等拷贝（期望 pass） -/
theorem cand_R4_ident_lane1 (x0 x1 x2 x3 : BitVec 8) :
    0 * x0 + 1 * x1 + 0 * x2 + 0 * x3 = x1 := by bv_decide
#print axioms cand_R4_ident_lane1

/-- 候选 N1_ones_not_ident：【应拒绝】全 1 阵 ⇒ 恒等（期望 reject） -/
theorem cand_N1_ones_not_ident (x0 x1 x2 x3 : BitVec 8) :
    1 * x0 + 1 * x1 + 1 * x2 + 1 * x3 = x0 := by bv_decide

/-- 候选 N2_diag_forgets_mul：【应拒绝】对角阵 ⇒ 权重直通（漏乘 x）（期望 reject） -/
theorem cand_N2_diag_forgets_mul (x0 x1 x2 x3 d0 d1 d2 d3 : BitVec 8) :
    d0 * x0 + 0 * x1 + 0 * x2 + 0 * x3 = d0 := by bv_decide
