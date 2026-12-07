"""Keep the consumer agent skill loadable and self-contained once copied."""

from pathlib import Path
import re
import unittest


SOURCE = Path(__file__).resolve().parents[2]
SKILL = SOURCE / "skills" / "liquid-prism"
LINK = re.compile(r"\]\(([^)#\s]+)(?:#[^)]*)?\)")
DART = re.compile(r"```dart\n(.*?)```", re.S)
STRING = re.compile(r"'(?:[^'\\]|\\.)*'")


def skill_files():
    return [SKILL / "SKILL.md", *sorted((SKILL / "references").glob("*.md"))]


class ConsumerSkillTest(unittest.TestCase):
    def test_frontmatter_names_the_skill_and_describes_when_to_use_it(self):
        text = (SKILL / "SKILL.md").read_text()
        match = re.match(r"---\n(.*?)\n---\n", text, re.S)
        self.assertIsNotNone(match, "SKILL.md needs YAML frontmatter")
        fields = dict(
            line.split(": ", 1) for line in match.group(1).splitlines()
        )
        self.assertEqual(fields.get("name"), "liquid-prism")
        description = fields.get("description", "")
        self.assertTrue(0 < len(description) <= 1024, description)

    def test_links_stay_inside_the_skill_and_resolve(self):
        for path in skill_files():
            for target in LINK.findall(path.read_text()):
                if re.match(r"[a-z]+:", target):
                    continue
                resolved = (path.parent / target).resolve()
                self.assertTrue(
                    resolved.is_relative_to(SKILL),
                    f"{path.name} links outside the skill: {target}",
                )
                self.assertTrue(
                    resolved.exists(), f"{path.name} links to missing {target}"
                )

    def test_every_reference_is_routed_from_skill_md(self):
        linked = set(LINK.findall((SKILL / "SKILL.md").read_text()))
        for reference in sorted((SKILL / "references").glob("*.md")):
            self.assertIn(f"references/{reference.name}", linked)

    def test_dart_snippets_carry_no_line_comments(self):
        for path in skill_files():
            for block in DART.findall(path.read_text()):
                self.assertNotIn(
                    "//", STRING.sub("''", block), f"comment in {path.name}"
                )

    def test_integration_guide_links_resolve(self):
        guide = SOURCE / "doc" / "agent_integration.md"
        for target in LINK.findall(guide.read_text()):
            if re.match(r"[a-z]+:", target):
                continue
            self.assertTrue(
                (guide.parent / target).resolve().exists(),
                f"agent_integration.md links to missing {target}",
            )


if __name__ == "__main__":
    unittest.main()
