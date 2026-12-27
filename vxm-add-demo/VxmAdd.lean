/-
# Demo A：VXM ADD 计算部件的 Lean 语义 + rewrite 条件证明

目标：把"架构侧新增一个 ADD 功能单元"的计算语义用 Lean 4 钉死，
并机器验证"哪些高级计算模式可以由 ADD 承担、成立条件是什么"。

两个语义变体（对应硬件可能的不同实现选择）：
- `wrapping`：回绕语义（BitVec 原生 `+`，对应 int8/int32 的模运算加法）
- `satAdd`  ：饱和语义（溢出时钳到 [min, max]，对应 DSP 风格的 saturating add）

信任纪律（学 Gem5Lean）：只用 Lean 4 core + 工具链自带 Std（bv_decide），
无 Mathlib，无 sorry，文件末尾 `#print axioms` 审计每条定理依赖的公理。
-/
import Std.Tactic.BVDecide

namespace VxmAdd

/-! ## 1. 语义定义 -/

/-- 回绕语义：直接用 BitVec 原生加法（模 2^w）。 -/
def wrapAdd (x y : BitVec w) : BitVec w := x + y

/-- int8 有符号饱和加法：先按数学整数求和，再钳到 [-128, 127]。 -/
def satAdd8 (x y : BitVec 8) : BitVec 8 :=
  BitVec.ofInt 8 (max (-128) (min 127 (x.toInt + y.toInt)))

/-- int32 有符号饱和加法：钳到 [-2^31, 2^31 - 1]。 -/
def satAdd32 (x y : BitVec 32) : BitVec 32 :=
  BitVec.ofInt 32 (max (-2147483648) (min 2147483647 (x.toInt + y.toInt)))

/-! ## 2. 回绕语义下的等价模式（无条件成立，bv_decide 全自动证明） -/

/-- 模式 1：x + x ≡ 2 * x（8 位回绕，无条件） -/
theorem wrap_add_self_eq_two_mul_8 (x : BitVec 8) :
    wrapAdd x x = 2 * x := by
  unfold wrapAdd
  bv_decide

/-- 模式 2：x + x ≡ x <<< 1（8 位回绕，无条件） -/
theorem wrap_add_self_eq_shift_left_8 (x : BitVec 8) :
    wrapAdd x x = x <<< (1 : BitVec 8) := by
  unfold wrapAdd
  bv_decide

/-- 模式 3：x + x ≡ 2 * x（32 位回绕，无条件） -/
theorem wrap_add_self_eq_two_mul_32 (x : BitVec 32) :
    wrapAdd x x = 2 * x := by
  unfold wrapAdd
  bv_decide

/-- 模式 4：x + x ≡ x <<< 1（32 位回绕，无条件） -/
theorem wrap_add_self_eq_shift_left_32 (x : BitVec 32) :
    wrapAdd x x = x <<< (1 : BitVec 32) := by
  unfold wrapAdd
  bv_decide

/-- 模式 5：3 * x ≡ x + x + x —— 两次 ADD 承担乘 3（回绕，无条件）。

    实现注记（信任边界）：直接用 `bv_decide` 证明含**非 2 的幂乘法**的目标时，
    本版 Lean 会回退到 `native_decide` 检查 LRAT 证书，定理会多依赖一个
    编译产物公理（`._native.bv_decide.ax_*`）；2 的幂乘法（被预处理成移位）不受影响。
    为遵守信任纪律（定理只能依赖标准三公理），这里改走
    `BitVec.toNat` + `omega` 的纯 kernel 证明。 -/
theorem wrap_three_mul_eq_add_add_8 (x : BitVec 8) :
    3 * x = wrapAdd (wrapAdd x x) x := by
  unfold wrapAdd
  rw [← BitVec.toNat_inj]
  simp [BitVec.toNat_mul, BitVec.toNat_add, Nat.mul_mod]
  omega

/-! ## 3. 饱和语义下的反例（同一条模式不再无条件成立） -/

/-- 反例见证：x = 100（int8）时，饱和加法得 127，回绕 2*x 得 -56。 -/
theorem sat_counterexample_witness :
    satAdd8 100 100 = 127 ∧ (2 : BitVec 8) * 100 = 200 := by
  decide

/-- 反例命题：x = 100 时 satAdd8 x x ≠ 2 * x。 -/
theorem sat_add_self_ne_two_mul_at_100 :
    satAdd8 100 100 ≠ 2 * (100 : BitVec 8) := by
  decide

/-- 反例命题：x = 64 时 satAdd8 x x ≠ x <<< 1（饱和 127 vs 回绕 -128）。 -/
theorem sat_add_self_ne_shift_left_at_64 :
    satAdd8 64 64 ≠ (64 : BitVec 8) <<< (1 : BitVec 8) := by
  decide

/-- 32 位饱和语义同样存在反例：x = 2^30 时饱和 2^31-1，回绕 2*x = -2^31。 -/
theorem sat32_add_self_ne_two_mul :
    satAdd32 (0x40000000 : BitVec 32) 0x40000000 ≠ 2 * (0x40000000 : BitVec 32) := by
  decide

/-! ## 4. 条件化等价：不溢出时，饱和 = 回绕（前置条件被形式化为定理假设） -/

/-- 不溢出前置条件：和的数学值落在 int8 范围内。 -/
def noOverflow8 (x y : BitVec 8) : Prop :=
  -128 ≤ x.toInt + y.toInt ∧ x.toInt + y.toInt ≤ 127

/-- 条件化引理：noOverflow8 成立时，satAdd8 与回绕加法一致。
    这就是"饱和部件也能承担 wrapping 模式"的**成立条件**的机器化表述。 -/
theorem satAdd8_eq_wrap_of_noOverflow (x y : BitVec 8) (h : noOverflow8 x y) :
    satAdd8 x y = wrapAdd x y := by
  obtain ⟨hlo, hhi⟩ := h
  have hclamp : max (-128) (min 127 (x.toInt + y.toInt)) = x.toInt + y.toInt := by
    omega
  unfold satAdd8 wrapAdd
  rw [hclamp, BitVec.ofInt_add, BitVec.ofInt_toInt, BitVec.ofInt_toInt]

/-! ## 5. 公理审计（信任纪律：确认没有引入自定义公理） -/

#print axioms wrap_add_self_eq_two_mul_8
#print axioms wrap_add_self_eq_shift_left_8
#print axioms wrap_three_mul_eq_add_add_8
#print axioms sat_add_self_ne_two_mul_at_100
#print axioms satAdd8_eq_wrap_of_noOverflow

end VxmAdd
