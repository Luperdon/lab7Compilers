#!/usr/bin/env python3
"""Build Graphviz CFG from LLVM IR (.ll) for named functions."""

import re
import sys
from pathlib import Path

TERMINATORS = re.compile(r"\b(ret|br|switch|indirectbr|invoke|callbr|resume)\b")
LABEL = re.compile(r"^([%]?[\w.-]+):\s*(?:;.*)?$")
DEFINE = re.compile(r"^define\b.*@([^(]+)\(")


def parse_functions(text: str) -> dict[str, list[tuple[str, list[str]]]]:
    lines = text.splitlines()
    functions: dict[str, list[tuple[str, list[str]]]] = {}
    current_fn = None
    current_block: tuple[str, list[str]] | None = None

    for line in lines:
        stripped = line.strip()
        if stripped.startswith(";"):
            continue

        m_def = DEFINE.match(stripped)
        if m_def:
            if current_fn and current_block:
                functions[current_fn].append(current_block)
            current_fn = m_def.group(1)
            functions[current_fn] = []
            current_block = ("entry", [])
            continue

        if stripped == "}" and current_fn:
            if current_block:
                functions[current_fn].append(current_block)
            current_fn = None
            current_block = None
            continue

        if current_fn is None:
            continue

        m_label = LABEL.match(stripped)
        if m_label:
            if current_block:
                functions[current_fn].append(current_block)
            current_block = (m_label.group(1), [])
            continue

        if current_block is not None and stripped:
            current_block[1].append(stripped)

    return functions


def successors(block_name: str, instrs: list[str]) -> list[str]:
    if not instrs:
        return []
    last = instrs[-1]
    out: list[str] = []

    if last.startswith("ret "):
        return []

    m_br = re.match(r"br i1 .+, label %(\S+), label %(\S+)", last)
    if m_br:
        return [m_br.group(1), m_br.group(2)]

    m_br_uncond = re.match(r"br label %(\S+)", last)
    if m_br_uncond:
        return [m_br_uncond.group(1)]

    m_switch = re.match(r"switch .+ \[,", last)
    if m_switch:
        for part in last.split(","):
            if "label %" in part:
                out.append(part.split("label %")[-1].strip())
        return out

    return []


def emit_dot(fn_name: str, blocks: list[tuple[str, list[str]]]) -> str:
    ids = {name: f"b{i}" for i, (name, _) in enumerate(blocks)}
    lines = [
        f"digraph \"{fn_name}\" {{",
        "  rankdir=TB;",
        '  node [shape=box, fontname="Consolas"];',
    ]

    for name, instrs in blocks:
        label = "\\n".join(instrs[:8])
        if len(instrs) > 8:
            label += "\\n..."
        label = label.replace('"', '\\"')
        lines.append(f'  {ids[name]} [label="{name}:\\n{label}"];')

    block_map = {name: instrs for name, instrs in blocks}
    for name, instrs in blocks:
        for succ in successors(name, instrs):
            if succ in ids:
                lines.append(f"  {ids[name]} -> {ids[succ]};")

    lines.append("}")
    return "\n".join(lines)


def main() -> int:
    if len(argv := sys.argv) < 3:
        print("Usage: llvm_ir_cfg.py <input.ll> <function> [output.dot]")
        return 1

    ll_path = Path(argv[1])
    fn_name = argv[2]
    out_path = Path(argv[3]) if len(argv) > 3 else ll_path.with_suffix(f".{fn_name}.dot")

    text = ll_path.read_text(encoding="utf-8", errors="replace")
    functions = parse_functions(text)
    if fn_name not in functions:
        print("Available functions:", ", ".join(sorted(functions)))
        return 1

    out_path.write_text(emit_dot(fn_name, functions[fn_name]), encoding="utf-8")
    print(out_path)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
