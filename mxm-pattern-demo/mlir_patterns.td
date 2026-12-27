// 由 Lean 验证规则自动生成的 MLIR rewrite pattern 骨架（需人工补全 dialect 绑定）
// 每条注释行上方标注支持它的 Lean 定理与信任等级

// [对角阵 ⇒ per-channel 缩放] 支持定理：cand_R1_diag_lane0 等；信任等级：kernel 纯净
// def : Pat<(mxm.matvec (mxm.diag $d), $x), (vxm.mul $d, $x)>;

// [全 1 阵 ⇒ 跨 lane 求和（归约）] 支持定理：cand_R2_ones_lane0 等；信任等级：kernel 纯净
// def : Pat<(mxm.matvec mxm.ones, $x), (vxm.broadcast (vxm.reduce_add $x))>;

// [行广播阵 ⇒ 所有 lane 输出同一标量（广播）] 支持定理：cand_R3_bcast_uniform 等；信任等级：kernel 纯净
// def : Pat<(mxm.matvec (mxm.broadcast_rows $v), $x), (vxm.broadcast (mxm.dot $v, $x))>;

// [单位阵 ⇒ 恒等拷贝] 支持定理：cand_R4_ident_lane1 等；信任等级：kernel 纯净
// def : Pat<(mxm.matvec mxm.ident, $x), $x>;
