from pathlib import Path
import unittest
from typing import Optional


ROOT = Path(__file__).resolve().parents[1]
LICENSE_NOTICES = {"LICENSE", "LICENSE-CODE", "LICENSE-CONTENT"}
ROOT_CONTENT = {
    "AGENTS.md",
    "CATALOG.md",
    "CATALOG-EN.md",
    "CHANGELOG.md",
    "CONTRIBUTING.md",
    "FEEDBACK.md",
    "README.md",
    "RELEASING.md",
    "SECURITY-AUDIT.md",
    "SOURCES.md",
}
ROOT_CODE = {"install.ps1", "validate_skills.py", "VERSION"}


def license_scope(relative_path: str) -> Optional[str]:
    path = Path(relative_path)
    parts = path.parts

    if relative_path in LICENSE_NOTICES:
        return "notice"
    if relative_path in ROOT_CODE:
        return "code"
    if relative_path in ROOT_CONTENT or relative_path == "docs/ROADMAP.md":
        return "content"
    if parts[:2] == (".github", "workflows"):
        return "code"
    if relative_path == ".github/dependabot.yml":
        return "code"
    if len(parts) >= 3 and parts[:2] == (".github", "ISSUE_TEMPLATE") and path.suffix == ".md":
        return "content"
    if parts and parts[0] == "INTEGRATION" and path.suffix == ".md":
        return "content"
    if parts and parts[0] == "skills":
        if "scripts" in parts:
            return "code"
        if path.name == "SKILL.md" or "references" in parts:
            return "content"
    if parts and parts[0] == "tests":
        if path.suffix in {".py", ".ps1"}:
            return "code"
        if path.suffix in {".md", ".json"}:
            return "content"
    return None


class LicenseScopeTests(unittest.TestCase):
    def test_every_repository_file_has_one_explicit_license_scope(self):
        unclassified = []
        unexpected_symlinks = []

        for path in ROOT.rglob("*"):
            relative = path.relative_to(ROOT).as_posix()
            if ".git" in path.parts or "__pycache__" in path.parts:
                continue
            if path.is_symlink():
                unexpected_symlinks.append(relative)
                continue
            if not path.is_file():
                continue
            if license_scope(relative) is None:
                unclassified.append(relative)

        self.assertEqual(unexpected_symlinks, [], "Repository files must not be symlinks")
        self.assertEqual(unclassified, [], "Every file must be assigned to a license scope")

    def test_bilingual_readme_distinguishes_test_code_from_written_fixtures(self):
        readme = (ROOT / "README.md").read_text(encoding="utf-8")

        for marker in (
            "automated test code",
            "written/JSON evaluation fixtures",
            "программный код тестов",
            "текстовые/JSON-фикстуры оценивания",
        ):
            with self.subTest(marker=marker):
                self.assertIn(marker, readme)

    def test_license_notices_document_the_current_scope_patterns(self):
        code_license = (ROOT / "LICENSE-CODE").read_text(encoding="utf-8")
        content_license = (ROOT / "LICENSE-CONTENT").read_text(encoding="utf-8")

        for pattern in (
            "install.ps1",
            "validate_skills.py",
            "skills/**/scripts/**",
            "tests/**/*.py",
            "tests/**/*.ps1",
            ".github/workflows/**",
            ".github/dependabot.yml",
            "VERSION",
        ):
            with self.subTest(scope="code", pattern=pattern):
                self.assertIn(pattern, code_license)

        for pattern in (
            "skills/**/SKILL.md",
            "skills/**/references/**",
            "CHANGELOG.md",
            "CONTRIBUTING.md",
            "FEEDBACK.md",
            "RELEASING.md",
            "SECURITY-AUDIT.md",
            "INTEGRATION/**/*.md",
            "docs/ROADMAP.md",
            "tests/**/*.md",
            "tests/**/*.json",
            ".github/ISSUE_TEMPLATE/**/*.md",
        ):
            with self.subTest(scope="content", pattern=pattern):
                self.assertIn(pattern, content_license)


if __name__ == "__main__":
    unittest.main()
