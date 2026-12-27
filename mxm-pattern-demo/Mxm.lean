/-
# Demo B：MXM 功能语义（架构侧单一事实来源）

4-lane 实例化的 MXM 矩阵-向量乘语义，作为模式发现管道的"架构语义"输入。
枚举器（enumerate.py）以此为准展开候选规则；本文件只定义语义与结构模板，
不含定理（定理由管道生成并验证，见 Candidates.lean）。

对应 Zhen：MXM 的 stationary 权重轴 ≈ 本文件的 Mat 行结构；
lane ≈ 输出向量的分量下标。规模为演示取 4（Zhen 实际 320），
非参数化实例的局限记录在 README「局限与下一步」。
-/
import Std.Tactic.BVDecide

namespace Mxm

/-- lane 数（演示实例） -/
def LANES : Nat := 4

/-- 向量：4 lane 的 8 位有符号（BitVec 回绕语义） -/
abbrev Vec := Fin LANES → BitVec 8

/-- 矩阵：行 ≈ 每个输出 lane 的权重行 -/
abbrev Mat := Fin LANES → Fin LANES → BitVec 8

/-- 点积：一个输出 lane 的计算 -/
def dot (a x : Vec) : BitVec 8 :=
  a 0 * x 0 + a 1 * x 1 + a 2 * x 2 + a 3 * x 3

/-- MXM 功能语义：matVec A x，第 i 个 lane = 第 i 个权重行与 x 的点积 -/
def matVec (A : Mat) (x : Vec) : Vec := fun i => dot (A i) x

/-! ## 结构模板（枚举器的"积木"） -/

/-- 单位阵 -/
def ident : Mat := fun i j => if i = j then 1 else 0

/-- 对角阵：diag d 的第 i 行只有第 i 列非零（per-channel 缩放的载体） -/
def diag (d : Vec) : Mat := fun i j => if i = j then d i else 0

/-- 全 1 阵：每行都是全 1（归约/求和的载体） -/
def onesMat : Mat := fun _ _ => 1

/-- 行广播阵：每一行都是同一个 v（stationary 权重广播的载体） -/
def broadcastRows (v : Vec) : Mat := fun _ j => v j

end Mxm
