# zhen-lean-demos

用 Lean 4 验证"架构语义 → 编译器知识"自动化关联的两个最小 Demo，
面向 Zhen 工具链（MLIR 编译器 / 架构模拟器 / RTL 多层 Spec 协同）的可行性研究。

- **Demo A**（`vxm-add-demo/`）：VXM ADD 功能单元的 Lean 语义（回绕 / 饱和双变体）
  + 10 条机器验证定理——证明"计算模式及其成立条件"可以被机器钉死，
  条件以定理假设形式存在，语义变更即证明断裂。
- **Demo B**（`mxm-pattern-demo/`）：从 MXM 架构语义自动推导编译器 pattern 的
  管道原型——枚举器生成候选 → `bv_decide` 验证 → `#print axioms` 信任分级 →
  生成规则库报告与 MLIR pattern 骨架；错误 pattern 自动拦截。

详细汇报见 [`汇报.md`](汇报.md)。

## 复现

```bash
# Demo A（需 Lean 4，bv_decide 在工具链自带 Std 中）
lean vxm-add-demo/VxmAdd.lean

# Demo B（Python + lean 在 PATH 中；脚本内路径需按实际调整）
cd mxm-pattern-demo && python enumerate.py
```

## 信任纪律

所有定理仅依赖 Lean 标准公理（`propext` / `Classical.choice` / `Quot.sound`），
无 `sorry`、无自定义公理；`#print axioms` 审计内置在 Demo B 管道中，
含 `native_decide` 编译产物公理的规则会被显式降级标注。
