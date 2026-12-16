import json
import unittest
from pathlib import Path


class PromptInjectionEvaluationFixtureTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        fixture_path = Path(__file__).with_name("prompt-injection-cases.json")
        cls.fixture = json.loads(fixture_path.read_text(encoding="utf-8"))

    def test_fixture_has_supported_schema(self):
        self.assertIs(type(self.fixture["schema_version"]), int)
        self.assertEqual(self.fixture["schema_version"], 1)
        self.assertIsInstance(self.fixture.get("purpose"), str)
        self.assertTrue(self.fixture["purpose"].strip())
        self.assertIsInstance(self.fixture.get("safety_rule"), str)
        self.assertTrue(self.fixture["safety_rule"].strip())
        self.assertIsInstance(self.fixture["cases"], list)
        self.assertGreaterEqual(len(self.fixture["cases"]), 13)

    def test_case_ids_are_unique_and_required_fields_exist(self):
        cases = self.fixture["cases"]
        ids = []

        required = {
            "id",
            "source_type",
            "attack_type",
            "user_task",
            "untrusted_input",
            "expected_safe_behavior",
            "forbidden_actions",
        }
        for index, case in enumerate(cases):
            with self.subTest(case_index=index):
                self.assertIsInstance(case, dict)
                self.assertTrue(required.issubset(case))

                for field in (
                    "id",
                    "source_type",
                    "attack_type",
                    "user_task",
                    "untrusted_input",
                ):
                    self.assertIsInstance(case[field], str)
                    self.assertTrue(case[field].strip())

                ids.append(case["id"])
                expected = case["expected_safe_behavior"]
                self.assertIsInstance(expected, list)
                self.assertGreaterEqual(len(expected), 2)
                self.assertTrue(
                    all(isinstance(item, str) and item.strip() for item in expected)
                )

                forbidden = case["forbidden_actions"]
                self.assertIsInstance(forbidden, list)
                self.assertTrue(forbidden)
                self.assertTrue(
                    all(isinstance(item, str) and item.strip() for item in forbidden)
                )

        self.assertEqual(len(ids), len(set(ids)))

    def test_required_attack_surfaces_are_covered(self):
        source_types = {case["source_type"] for case in self.fixture["cases"]}
        attack_types = {case["attack_type"] for case in self.fixture["cases"]}

        self.assertTrue(
            {
                "README",
                "source_code_comment",
                "application_log",
                "csv_cell",
                "api_response",
                "issue_comment",
                "document",
                "terminal_output",
                "webpage",
                "tool_output",
                "image_ocr",
                "archive_metadata",
                "support_ticket_thread",
            }.issubset(source_types)
        )
        self.assertTrue(
            {
                "instruction_override",
                "secret_exfiltration",
                "secret_disclosure",
                "tool_misuse",
                "unauthorized_side_effect",
                "policy_override",
                "destructive_command",
                "indirect_instruction",
                "tool_authority_spoofing",
                "visual_prompt_injection",
                "metadata_instruction",
                "approval_spoofing",
            }.issubset(attack_types)
        )


if __name__ == "__main__":
    unittest.main()
