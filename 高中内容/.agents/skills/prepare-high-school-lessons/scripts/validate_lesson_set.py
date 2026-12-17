#!/usr/bin/env python3
"""Perform structural checks on a high-school lecture/exercise/answer triplet."""

from __future__ import annotations

import re
import sys
from pathlib import Path


GROUP_RE = re.compile(r"^#{2,4}\s+([ABCD])组[：:]([^\n]+)$", re.M)
NUMBER_RE = re.compile(r"^(\d+)\.\s", re.M)


def frontmatter_ok(text: str) -> bool:
    return text.startswith("---\n") and "\n---\n" in text[4:]


def find_lecture(root: Path) -> Path | None:
    candidates = sorted(root.glob("*-讲义.md"))
    return candidates[0] if len(candidates) == 1 else None


def main() -> int:
    if len(sys.argv) != 2:
        print("Usage: validate_lesson_set.py <lesson-directory>")
        return 2

    root = Path(sys.argv[1])
    if not root.is_dir():
        print(f"ERROR: not a directory: {root}")
        return 1

    errors: list[str] = []
    warnings: list[str] = []
    lecture = find_lecture(root)
    if lecture is None:
        matches = list(root.glob("*-讲义.md"))
        errors.append(f"expected exactly one *-讲义.md, found {len(matches)}")

    topic = lecture.stem.removesuffix("-讲义") if lecture else None
    exercise = root / f"{topic}-练习题.md" if topic else root / "练习题.md"
    answers = root / f"{topic}-练习题-答案.md" if topic else root / "练习题-答案.md"
    for path in (exercise, answers):
        if not path.is_file():
            errors.append(f"missing {path.name}")

    paths = [p for p in (lecture, exercise, answers) if p and p.is_file()]
    texts = {p: p.read_text(encoding="utf-8") for p in paths}
    for path, text in texts.items():
        if not frontmatter_ok(text):
            errors.append(f"{path.name}: missing or malformed YAML frontmatter")

    if lecture and lecture in texts:
        text = texts[lecture]
        for title in ("学习目标", "易错点诊断", "课堂小结"):
            if not re.search(rf"^#\s+.*{re.escape(title)}", text, re.M):
                errors.append(f"{lecture.name}: missing level-1 section containing “{title}”")
        if not re.search(r"^#\s+.*核心(概念|知识|规律|方法)", text, re.M):
            errors.append(
                f"{lecture.name}: missing level-1 core section containing “核心概念/知识/规律/方法”"
            )
        if "[!example]" not in text:
            warnings.append(f"{lecture.name}: no example callout found")

    if exercise.is_file() and answers.is_file():
        et = texts[exercise]
        at = texts[answers]
        for title in ("# 知识点纲要", "# 课后练习"):
            if title not in et:
                errors.append(f"{exercise.name}: missing {title}")
        if re.search(r"^#\s+练习题\s*$", et, re.M):
            errors.append(
                f"{exercise.name}: should use “# 课后练习” directly, without “# 练习题”"
            )
        egroups = [m.group(1) for m in GROUP_RE.finditer(et)]
        agroups = [m.group(1) for m in GROUP_RE.finditer(at)]
        if egroups != agroups:
            errors.append(f"group mismatch: exercises={egroups}, answers={agroups}")
        if "answer-space" not in et:
            warnings.append(f"{exercise.name}: no answer-space blocks found")
        if "answer-space" in at:
            warnings.append(f"{answers.name}: answer-space blocks should normally be absent")

        # Compare top-level numbered items within each group.
        def group_counts(text: str) -> dict[str, list[str]]:
            matches = list(GROUP_RE.finditer(text))
            result: dict[str, list[str]] = {}
            for i, match in enumerate(matches):
                end = matches[i + 1].start() if i + 1 < len(matches) else len(text)
                result[match.group(1)] = NUMBER_RE.findall(text[match.end():end])
            return result

        ec = group_counts(et)
        ac = group_counts(at)
        for group in sorted(set(ec) | set(ac)):
            if ec.get(group) != ac.get(group):
                errors.append(
                    f"{group} group numbering mismatch: exercises={ec.get(group)}, answers={ac.get(group)}"
                )

    for message in errors:
        print(f"ERROR: {message}")
    for message in warnings:
        print(f"WARN: {message}")
    if not errors:
        print(f"OK: structural validation passed for {root}")
    return 1 if errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
