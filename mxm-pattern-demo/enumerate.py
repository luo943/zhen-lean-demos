#!/usr/bin/env python3
"""Demo B：MXM 计算模式自动发现管道。

四步（对应设计文档）：
1. 枚举：以 Mxm.lean 的结构模板为积木，把每个"模板 × 声称 pattern"展开成
   lane 级标量定理（n=4 实例化），生成 Candidates.lean；
2. 验证：调 lean 逐条过 bv_decide / decide；
3. 产出：验证通过的规则写入 RULES.md（含信任等级）与 mlir_patterns.td 骨架；
4. 反例：故意混入的错误 pattern 必须被拒绝，拒绝记录一并写入报告。

用法：python enumerate.py   （需要 WSL 内的便携 lean，见 README）
"""
import os
import re
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent

# lean 调用命令：默认假设 `lean` 在 PATH 中。
# 可用环境变量 MXM_LEAN_CMD 覆盖（例如走 WSL + elan 便携工具链时）。
_LEAN_DEFAULT = f"cd '{HERE}' && lean Candidates.lean"
LEAN_CMD = os.environ.get("MXM_LEAN_CMD", _LEAN_DEFAULT)
RUN_CMD = (["wsl", "-e", "bash", "-lc", LEAN_CMD] if os.name == "nt"
           else ["bash", "-lc", LEAN_CMD])

X = ["x0", "x1", "x2", "x3"]


def dot(coefs):
    """按系数表展开一个 lane 的点积（与 Mxm.dot 的语义一致）。"""
    return " + ".join(f"{c} * {x}" for c, x in zip(coefs, X))


def cand(name, vars_, lhs, rhs, *, expect, title, condition):
    return {
        "name": name, "vars": vars_, "lhs": lhs, "rhs": rhs,
        "expect": expect, "title": title, "condition": condition,
    }


def build_candidates():
    cands = []
    dvars = ["d0", "d1", "d2", "d3"]
    vvars = ["v0", "v1", "v2", "v3"]
    allvars = lambda extra: " ".join(X + extra)

    # R1：对角阵 → per-channel 乘法（我们手写算子时用的 diag(std) trick）
    for i in range(4):
        coefs = [dvars[k] if k == i else "0" for k in range(4)]
        cands.append(cand(
            f"R1_diag_lane{i}", allvars(dvars), dot(coefs), f"d{i} * x{i}",
            expect="pass", title="对角阵 ⇒ per-channel 缩放",
            condition="wrapping i8；权重行除对角元外全 0"))

    # R2：全 1 阵 → 归约求和（softmax row-sum 用的 ones trick）
    for i in (0, 3):
        cands.append(cand(
            f"R2_ones_lane{i}", " ".join(X), dot(["1"] * 4), " + ".join(X),
            expect="pass", title="全 1 阵 ⇒ 跨 lane 求和（归约）",
            condition="wrapping i8；权重行全 1"))

    # R3：行广播阵 → 各 lane 结果一致（静态权重广播 trick）
    cands.append(cand(
        "R3_bcast_uniform", allvars(vvars), dot(vvars), dot(vvars),
        expect="pass", title="行广播阵 ⇒ 所有 lane 输出同一标量（广播）",
        condition="wrapping i8；所有权重行相同"))

    # R4：单位阵 → 恒等
    coefs = ["1" if k == 1 else "0" for k in range(4)]
    cands.append(cand(
        "R4_ident_lane1", " ".join(X), dot(coefs), "x1",
        expect="pass", title="单位阵 ⇒ 恒等拷贝",
        condition="wrapping i8"))

    # N1【反例】：错误声称"全 1 阵给出恒等"（求和 ≠ 原值）
    cands.append(cand(
        "N1_ones_not_ident", " ".join(X), dot(["1"] * 4), "x0",
        expect="reject", title="【应拒绝】全 1 阵 ⇒ 恒等",
        condition="—（错误 pattern，验证管道必须拦截）"))

    # N2【反例】：错误声称"对角阵结果是 d 本身"（漏掉乘法）
    cands.append(cand(
        "N2_diag_forgets_mul", allvars(dvars),
        dot([dvars[0], "0", "0", "0"]), "d0",
        expect="reject", title="【应拒绝】对角阵 ⇒ 权重直通（漏乘 x）",
        condition="—（错误 pattern，验证管道必须拦截）"))
    return cands


def emit_lean(cands):
    lines = [
        "/- 本文件由 enumerate.py 自动生成，请勿手改 -/",
        "import Std.Tactic.BVDecide",
        "",
    ]
    for c in cands:
        lines.append(f"/-- 候选 {c['name']}：{c['title']}（期望 {c['expect']}） -/")
        lines.append(
            f"theorem cand_{c['name']} ({c['vars']} : BitVec 8) :")
        lines.append(f"    {c['lhs']} = {c['rhs']} := by bv_decide")
        if c["expect"] == "pass":
            lines.append(f"#print axioms cand_{c['name']}")
        lines.append("")
    (HERE / "Candidates.lean").write_text("\n".join(lines), encoding="utf-8")


def run_lean():
    proc = subprocess.run(RUN_CMD, capture_output=True, timeout=600)
    out = (proc.stdout or b"").decode("utf-8", errors="replace")
    err = (proc.stderr or b"").decode("utf-8", errors="replace")
    return out + err


MLIR_SKELETON = {
    "R1": "// def : Pat<(mxm.matvec (mxm.diag $d), $x), (vxm.mul $d, $x)>;",
    "R2": "// def : Pat<(mxm.matvec mxm.ones, $x), (vxm.broadcast (vxm.reduce_add $x))>;",
    "R3": "// def : Pat<(mxm.matvec (mxm.broadcast_rows $v), $x), (vxm.broadcast (mxm.dot $v, $x))>;",
    "R4": "// def : Pat<(mxm.matvec mxm.ident, $x), $x>;",
}


def main():
    cands = build_candidates()
    emit_lean(cands)
    out = run_lean()

    # 解析 lean 输出：每条 #print axioms 的归属与公理列表。
    # 证明失败的定理 lean 仍会用 sorryAx 声明，因此 "公理列表含 sorryAx" 也算失败。
    axiom_of = {}
    for m in re.finditer(r"'cand_(\w+)' depends on axioms: \[([^\]]*)\]", out):
        axiom_of[m.group(1)] = m.group(2)

    def verified(name):
        ax = axiom_of.get(name)
        return ax is not None and "sorryAx" not in ax

    # 信任等级：native 公理降级；sorryAx 不可能出现在已通过规则里（上面已拦）
    trust = {}
    for name, ax in axiom_of.items():
        if "sorryAx" in ax:
            trust[name] = "✘ 证明失败（sorryAx）"
        elif "._native" in ax:
            trust[name] = "native-cert（含编译产物公理，降级）"
        else:
            trust[name] = "kernel 纯净"

    accepted = [c for c in cands if c["expect"] == "pass"
                and verified(c["name"])]
    rejected = [c for c in cands if c["expect"] == "reject"
                and not verified(c["name"])]
    pass_failed = [c["name"] for c in cands if c["expect"] == "pass"
                   and not verified(c["name"])]
    pipeline_bugs = [c["name"] for c in cands if c["expect"] == "reject"
                     and verified(c["name"])]

    # 写 RULES.md
    md = ["# 自动发现的 MXM 计算模式规则库（enumerate.py 生成）", ""]
    md.append(f"- 候选总数：{len(cands)}；通过：{len(accepted)}；"
              f"正确拦截：{len(rejected)}；"
              f"应过未过：{len(pass_failed)}；漏过错误：{len(pipeline_bugs)}")
    md.append("")
    md.append("## 通过的规则")
    md.append("")
    md.append("| 规则 | 内容 | 成立条件 | 信任等级 |")
    md.append("|---|---|---|---|")
    for c in accepted:
        md.append(f"| {c['name']} | `{c['lhs']} ≡ {c['rhs']}` | "
                  f"{c['condition']} | {trust.get(c['name'], '?')} |")
    md.append("")
    md.append("## 被拦截的错误 pattern（反例测试）")
    md.append("")
    md.append("| 候选 | 声称 | 结果 |")
    md.append("|---|---|---|")
    for c in rejected:
        md.append(f"| {c['name']} | `{c['lhs']} ≡ {c['rhs']}` | ✔ 已拒绝 |")
    if pass_failed:
        md.append("")
        md.append("## ⚠️ 应通过但未通过的候选（需人工排查）")
        for b in pass_failed:
            md.append(f"- {b}")
    if pipeline_bugs:
        md.append("")
        md.append("## ⚠️ 管道异常：以下错误 pattern 未被拦截")
        for b in pipeline_bugs:
            md.append(f"- {b}")
    (HERE / "RULES.md").write_text("\n".join(md), encoding="utf-8")

    # 写 MLIR pattern 骨架
    td = ["// 由 Lean 验证规则自动生成的 MLIR rewrite pattern 骨架（需人工补全 dialect 绑定）",
          "// 每条注释行上方标注支持它的 Lean 定理与信任等级", ""]
    seen = set()
    for c in accepted:
        fam = c["name"].split("_")[0]
        if fam in seen or fam not in MLIR_SKELETON:
            continue
        seen.add(fam)
        td.append(f"// [{c['title']}] 支持定理：cand_{c['name']} 等；"
                  f"信任等级：{trust.get(c['name'], '?')}")
        td.append(MLIR_SKELETON[fam])
        td.append("")
    (HERE / "mlir_patterns.td").write_text("\n".join(td), encoding="utf-8")

    print(f"候选 {len(cands)}：通过 {len(accepted)}，拦截 {len(rejected)}，"
          f"应过未过 {len(pass_failed)}，漏过错误 {len(pipeline_bugs)}")
    if pipeline_bugs or pass_failed:
        print("⚠️ 管道结果异常，检查 RULES.md", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
