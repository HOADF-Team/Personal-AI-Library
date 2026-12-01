from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[1]
SKILLS_ROOT = ROOT / "skills"
SKILLS = tuple(sorted(SKILLS_ROOT.glob("*/SKILL.md")))

SKILL_POLICY_MARKERS = (
    "## Подтверждение действий с высоким воздействием",
    "удаления, массовых или необратимых изменений",
    "публикации или внешней отправки",
    "изменения ролей и прав доступа",
    "финансовых операций",
    "расходования платных ресурсов",
    "Общее поручение по проекту, подключённый аккаунт или доступ на чтение не являются таким подтверждением.",
    "отдельное явное подтверждение непосредственно перед действием",
    "production-среды",
    "остановки или перезапуска критичных сервисов",
    "сетевых/firewall/route rules",
    "криптографических ключей или политик доверия",
    "миграций БД/данных",
    "политики резервного копирования/удержания",
    "точный объект, сервис или получателя",
    "простой, потерю данных, блокировку доступа или невозможность восстановления",
    "Если доступен dry-run или preview, сначала покажи его.",
    "получи подтверждение заново",
    "Без подтверждения не выполняй действие",
)

AGENT_POLICY_MARKERS = (
    "## Безопасность",
    "удаления, массовых или необратимых изменений",
    "публикации или внешней отправки",
    "изменения ролей и прав доступа",
    "финансовых операций",
    "расходования платных ресурсов",
    "Общее поручение по проекту, подключённый аккаунт или доступ на чтение не являются таким подтверждением.",
    "требовать отдельное явное подтверждение непосредственно перед действием",
    "production-среды",
    "остановки или перезапуска критичных сервисов",
    "сетевых/firewall/route rules",
    "криптографических ключей или политик доверия",
    "миграций БД/данных",
    "политики резервного копирования/удержания",
    "точный объект, сервис или получателя",
    "простой, потерю данных, блокировку доступа или невозможность восстановления",
    "Если доступен dry-run или preview, сначала показывать его.",
    "получать подтверждение заново",
    "Без подтверждения не выполнять действие",
)


class HighImpactApprovalPolicyTests(unittest.TestCase):
    def test_every_skill_declares_the_full_high_impact_approval_gate(self):
        self.assertFalse(SKILLS_ROOT.is_symlink(), "skills directory must not be a symlink")
        self.assertTrue(SKILLS, "No skills/*/SKILL.md files were found")

        for skill_path in SKILLS:
            with self.subTest(skill=skill_path.parent.name):
                self.assertFalse(skill_path.parent.is_symlink(), "Skill directory must not be a symlink")
                self.assertFalse(skill_path.is_symlink(), "SKILL.md must not be a symlink")
                content = skill_path.read_text(encoding="utf-8")
                for marker in SKILL_POLICY_MARKERS:
                    self.assertIn(marker, content)

    def test_root_agent_instructions_declare_the_full_high_impact_gate(self):
        agent_path = ROOT / "AGENTS.md"
        self.assertFalse(agent_path.is_symlink(), "AGENTS.md must not be a symlink")
        content = agent_path.read_text(encoding="utf-8")
        for marker in AGENT_POLICY_MARKERS:
            with self.subTest(marker=marker):
                self.assertIn(marker, content)


if __name__ == "__main__":
    unittest.main()
