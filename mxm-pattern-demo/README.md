# Demo B：从 MXM 架构语义自动发现编译器 pattern（管道原型）

> 目的：验证"架构侧形式化描述功能单元后，编译器侧可用的计算模式能否自动推导并机器验证"。
> 结果：**管道端到端跑通**——10 个候选中 8 条规则自动验证通过（含我们手工发现的
> 对角阵 / ones 归约 / 权重广播三个 trick），2 条故意混入的错误 pattern 全部被拦截，
> 无误判。运行 `python enumerate.py` 可复现（约 30 秒）。

## 管道四步

1. **枚举**（`enumerate.py`）：以 `Mxm.lean` 的结构模板（单位阵/对角阵/全 1 阵/行广播阵）
   为积木，把"模板 × 声称 pattern"展开成 lane 级标量定理，生成 `Candidates.lean`；
2. **验证**：调 `lean`，每条候选由 `bv_decide` 判定；
3. **产出**：通过的规则写入 `RULES.md`（含成立条件与信任等级），并生成
   `mlir_patterns.td` 骨架供编译器侧 review 入库；
4. **反例**：2 条错误 pattern（"全 1 阵⇒恒等"、"对角阵⇒权重直通"）必须被拒绝——
   防止管道只放不拦。

## 关键工程发现

1. **枚举器不需要被信任**。它负责把矩阵语义"降维"成纯标量 BitVec 恒等式——
   因为试验发现 `bv_decide` 不能直接处理 `Fin n → BitVec 8` 的函数应用
   （会把 `x 0` 抽象成两个不同变量，报 spurious counterexample）。降维在枚举器里做，
   枚举器写错只会导致漏报（候选被拒绝），不会导致错报——正确性完全由 Lean kernel 兜底。
2. **信任等级是真实存在的分级**。全部 8 条通过规则均为"kernel 纯净"
   （只依赖 `[propext, Classical.choice, Quot.sound]`）；但探测性试验
   （`a * b = b * a`，变量×变量的非线性乘法）会触发 `native_decide` 回退、
   定理依赖编译产物公理——管道已把 `#print axioms` 审计做成强制环节，
   一旦某条规则落入"native-cert"级别会在 RULES.md 中显式降级标注。
3. **我们手工发现的三招全部被机器重新发现**：
   - 对角阵 ⇒ per-channel 缩放（`diag(std)·x`，当初为绕开 requantize 标量限制想出的 trick）；
   - 全 1 阵 ⇒ 跨 lane 归约（softmax 的 row-sum）；
   - 行广播阵 ⇒ 静态权重广播（softmax 分母广播）。
   这正是"架构新增功能单元后，编译器侧本应自动获得的知识"。

## 文件

| 文件 | 角色 |
|---|---|
| `Mxm.lean` | 架构语义（matVec/dot + 4 个结构模板），管道的单一事实来源 |
| `enumerate.py` | 枚举器 + 验证驱动 + 报告生成（管道本体，约 200 行） |
| `Candidates.lean` | 生成的候选定理（10 条，勿手改） |
| `RULES.md` | 规则库报告（通过 8 条 + 拦截 2 条 + 信任等级） |
| `mlir_patterns.td` | 生成的 MLIR rewrite pattern 骨架（注释级，需人工补全绑定） |

## 局限与下一步

- **n=4 实例化，非参数化证明**：当前验证的是 4-lane 具体实例（Zhen 实际 320）。
  演示"机制可行"足够；生产化需要两条路之一：(a) 对每个目标规模实例化重跑
  （translation-validation 思路，Alive2 同款，320 lane 时需评估 bv_decide 耗时）；
  (b) 对规则做 n 参数化的一般性证明（归纳法，工作量上升到 Demo A 的数倍）。
- **成立条件目前是文字列**：`wrapping i8` 等条件以元数据形式附在规则上，
  下一步应像 Demo A 的 `noOverflow8` 那样形式化为定理假设（条件化等价）。
- **只覆盖功能语义**：发射约束、stream-token、latency 等微架构契约不在本管道内
  （对应调研结论：功能层与调度层分离，后者需单独建模）。

## 复现

```bash
# Windows Git Bash（lean 通过 WSL 调用，工具链在 .tools/elan/）
cd lean/mxm-pattern-demo
python enumerate.py
# 退出码 0 = 管道正常（应过的全过、应拦的全拦）
```
