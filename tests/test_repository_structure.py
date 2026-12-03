"""Keep documentation links, version metadata and deploy/test separation intact."""

from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
CANONICAL_DOCS = (
    "README.md",
    "SECURITY.md",
    "docs/ARCHITECTURE.md",
    "docs/PRD.md",
    "docs/DEVELOPMENT.md",
    "docs/DECISIONS.md",
    "docs/TEST_REPORT.md",
    "docs/RELEASE_REVIEW.md",
    "docs/SECURITY_REMEDIATION.md",
    "docs/IT_REVIEW.md",
    "docs/IT_SECURITY_RELEASE_NOTE.md",
    "deploy/README-PILOT.md",
)


class RepositoryStructureTests(unittest.TestCase):
    def test_current_markdown_links_point_to_existing_paths(self):
        # Historical archive and dated audit are intentionally excluded;
        # external URLs and in-document anchors are not filesystem paths.
        pattern = re.compile(r"!?\[[^\]\n]*\]\(([^)\n]+)\)")
        for name in CANONICAL_DOCS:
            source = ROOT / name
            self.assertTrue(source.is_file(), name)
            for url in pattern.findall(source.read_text(encoding="utf-8")):
                if url.startswith(("http:", "https:", "mailto:", "#")):
                    continue
                path = url.split("#", 1)[0]
                if not path:
                    continue
                target = (source.parent / path).resolve()
                with self.subTest(document=name, target=path):
                    self.assertTrue(target.exists(), f"{name}: missing {path}")

    def test_readme_notification_previews_are_valid_small_pngs(self):
        import hashlib
        import struct

        # Derived exclusively from the previously approved reminder illustrations.
        expected_hashes = {
            "water": "af290d3d024072415df91ff188bfb42fc9cf3f4453deb052605166b6f9aa890d",
            "movement": "b095d941937646e5fb1cd8d9d93d638f5a47a3d5f490bb11e54321a42d666bba",
        }
        readme = (ROOT / "README.md").read_text(encoding="utf-8")
        for name, expected_hash in expected_hashes.items():
            path = f"assets/readme/reminder-{name}.png"
            with self.subTest(image=path):
                self.assertIn(f"]({path})", readme)
                data = (ROOT / path).read_bytes()
                self.assertLess(len(data), 16 * 1024)
                self.assertTrue(data.startswith(bytes.fromhex("89504e470d0a1a0a")))
                self.assertEqual(struct.unpack(">II", data[16:24]), (96, 96))
                self.assertEqual(hashlib.sha256(data).hexdigest(), expected_hash)

    def test_readme_approved_app_logo_is_valid(self):
        import hashlib
        import struct

        image_path = "assets/readme/app-logo.png"
        readme = (ROOT / "README.md").read_text(encoding="utf-8")
        self.assertIn('src="' + image_path + '"', readme)
        data = (ROOT / image_path).read_bytes()
        self.assertLess(len(data), 16 * 1024)
        self.assertTrue(data.startswith(bytes.fromhex("89504e470d0a1a0a")))
        self.assertEqual(struct.unpack(">II", data[16:24]), (128, 128))
        self.assertEqual(
            hashlib.sha256(data).hexdigest(),
            "82b260dd9106b6b31f722eca9922006287947cb1c01ad30406f2ddcedf1445c9",
        )

    def test_version_resources_match_build_and_pilot(self):
        cmake = (ROOT / "CMakeLists.txt").read_text(encoding="utf-8")
        m = re.search(
            r"project\(WorkplaceWellnessReminder VERSION (\d+\.\d+\.\d+) LANGUAGES",
            cmake,
        )
        self.assertIsNotNone(m)
        version = m.group(1)
        manifest = (ROOT / "assets/app.manifest").read_text(encoding="utf-8")
        self.assertIn(f'version="{version}.0"', manifest)
        readme = (ROOT / "README.md").read_text(encoding="utf-8")
        self.assertIn(f"v{version} engineering", readme)
        pilot = (ROOT / "deploy/README-PILOT.md").read_text(encoding="utf-8")
        self.assertIn(f"ExpectedVersion {version}.0", pilot)

    def test_deploy_contains_no_ci_tests(self):
        deploy = ROOT / "deploy"
        self.assertFalse(list(deploy.glob("Test-*.ps1")))
        self.assertFalse((deploy / "Measure-Resources.ps1").exists())
        expected = {
            "Install-CurrentUser.ps1", "Uninstall-CurrentUser.ps1",
            "Detect-CurrentUser.ps1", "Verify-TrustedPackage.ps1",
        }
        self.assertEqual({p.name for p in deploy.glob("*.ps1")}, expected)
        self.assertEqual(len(list((ROOT / "tests/windows").glob("Test-*.ps1"))), 6)

    def test_ci_does_not_publish_pr_binaries_or_persist_credentials(self):
        workflow = (ROOT / ".github/workflows/build.yml").read_text(
            encoding="utf-8"
        )
        self.assertNotIn("pull_request_target:", workflow)
        self.assertIn("persist-credentials: false", workflow)
        self.assertIn("github.event_name != 'pull_request'", workflow)
        self.assertNotIn("deploy/Test-", workflow)
        self.assertIn("tests/windows/Test-Install-RoundTrip.ps1", workflow)


if __name__ == "__main__":
    unittest.main()
