# 自动发现的 MXM 计算模式规则库（enumerate.py 生成）

- 候选总数：10；通过：8；正确拦截：2；应过未过：0；漏过错误：0

## 通过的规则

| 规则 | 内容 | 成立条件 | 信任等级 |
|---|---|---|---|
| R1_diag_lane0 | `d0 * x0 + 0 * x1 + 0 * x2 + 0 * x3 ≡ d0 * x0` | wrapping i8；权重行除对角元外全 0 | kernel 纯净 |
| R1_diag_lane1 | `0 * x0 + d1 * x1 + 0 * x2 + 0 * x3 ≡ d1 * x1` | wrapping i8；权重行除对角元外全 0 | kernel 纯净 |
| R1_diag_lane2 | `0 * x0 + 0 * x1 + d2 * x2 + 0 * x3 ≡ d2 * x2` | wrapping i8；权重行除对角元外全 0 | kernel 纯净 |
| R1_diag_lane3 | `0 * x0 + 0 * x1 + 0 * x2 + d3 * x3 ≡ d3 * x3` | wrapping i8；权重行除对角元外全 0 | kernel 纯净 |
| R2_ones_lane0 | `1 * x0 + 1 * x1 + 1 * x2 + 1 * x3 ≡ x0 + x1 + x2 + x3` | wrapping i8；权重行全 1 | kernel 纯净 |
| R2_ones_lane3 | `1 * x0 + 1 * x1 + 1 * x2 + 1 * x3 ≡ x0 + x1 + x2 + x3` | wrapping i8；权重行全 1 | kernel 纯净 |
| R3_bcast_uniform | `v0 * x0 + v1 * x1 + v2 * x2 + v3 * x3 ≡ v0 * x0 + v1 * x1 + v2 * x2 + v3 * x3` | wrapping i8；所有权重行相同 | kernel 纯净 |
| R4_ident_lane1 | `0 * x0 + 1 * x1 + 0 * x2 + 0 * x3 ≡ x1` | wrapping i8 | kernel 纯净 |

## 被拦截的错误 pattern（反例测试）

| 候选 | 声称 | 结果 |
|---|---|---|
| N1_ones_not_ident | `1 * x0 + 1 * x1 + 1 * x2 + 1 * x3 ≡ x0` | ✔ 已拒绝 |
| N2_diag_forgets_mul | `d0 * x0 + 0 * x1 + 0 * x2 + 0 * x3 ≡ d0` | ✔ 已拒绝 |