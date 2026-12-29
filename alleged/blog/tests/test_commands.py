import tempfile
from pathlib import Path
from textwrap import dedent

from django.core.management import call_command
from django.test import TestCase


class TestFromMismiy(TestCase):

    def setUp(self):
        super().setUp()

        tmp_dir = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.src_dir = tmp_dir / "posts"
        self.dst_dir = tmp_dir / "content"
        self.src_dir.mkdir()
        self.dst_dir.mkdir()

    def test_copies_markdown_file(self):
        (self.src_dir / "2026-12-27-test.md").write_text(dedent("""\
            ---
            title: Test post
            author: Lydia Darcy
            tags:
            - frogs
            - clementines
            ---

            The most extraordinary thing happend on the way to the Forum.
            """))

        call_command("from_mismiy", str(self.src_dir), self.dst_dir)

        self.assertEqual(
            self.expected_file(self.dst_dir / "2026" / "2026-12-27-test.e"),
            dedent("""\
            Title: Test post
            Topics: frogs clementines

            The most extraordinary thing happend on the way to the Forum.
            """),
        )

    def test_prefixes_title(self):
        (self.src_dir / "2026-12-27-test.md").write_text(dedent("""\
            ---
            title: Test post
            author: Lydia Darcy
            tags:
            - frogs
            - clementines
            ---

            The most extraordinary thing happend on the way to the Forum.
            """))
        (self.src_dir / "2026-12-28-second.md").write_text(dedent("""\
            ---
            title: Second post
            ---

            Etc.
            """))

        call_command(
            "from_mismiy",
            str(self.src_dir),
            self.dst_dir,
            title_template="Manguswamp {ordinal}! {title}!",
        )

        self.assertEqual(
            self.expected_file(self.dst_dir / "2026" / "2026-12-27-test.e"),
            dedent("""\
            Title: Manguswamp 1! Test post!
            Topics: frogs clementines

            The most extraordinary thing happend on the way to the Forum.
            """),
        )
        self.assertEqual(
            self.expected_file(self.dst_dir / "2026" / "2026-12-28-second.e"),
            dedent("""\
            Title: Manguswamp 2! Second post!

            Etc.
            """),
        )

    def test_appends_colophon(self):
        (self.src_dir / "2026-12-27-test.md").write_text(dedent("""\
            ---
            title: Test post
            author: Lydia Darcy
            tags:
            - frogs
            - clementines
            ---

            The most extraordinary thing happend on the way to the Forum.
            """))

        call_command(
            "from_mismiy",
            str(self.src_dir),
            self.dst_dir,
            colophon_template="Originally published on [blog.example](https://blog.example/{name}).",
        )

        self.assertEqual(
            self.expected_file(self.dst_dir / "2026" / "2026-12-27-test.e"),
            dedent("""\
            Title: Test post
            Topics: frogs clementines

            The most extraordinary thing happend on the way to the Forum.

            Originally published on [blog.example](https://blog.example/2026-12-27-test).
            """),
        )

    def test_makes_tags_kebab_case_sigh(self):
        # Awkward design decisions by past me …
        (self.src_dir / "2026-12-27-test.md").write_text(dedent("""\
            ---
            title: Test post
            author: Lydia Darcy
            tags:
            - odds and sods
            - PyPI
            ---

            The most extraordinary thing happend on the way to the Forum.
            """))

        call_command(
            "from_mismiy",
            str(self.src_dir),
            self.dst_dir,
            extra_tags="flump,glorb",
        )

        self.assertEqual(
            self.expected_file(self.dst_dir / "2026" / "2026-12-27-test.e"),
            dedent("""\
            Title: Test post
            Topics: odds-and-sods pypi flump glorb

            The most extraordinary thing happend on the way to the Forum.
            """),
        )

    def test_makes_rfc822_style_object(self):
        # Would like the front matter to be Yaml but I think it needs to be RFC 822 …
        (self.src_dir / "2026-12-28-colon.md").write_text(dedent("""\
            ---
            title: Test post
            ---

            The most extraordinary thing happend on the way to the Forum.
            """))

        call_command(
            "from_mismiy",
            str(self.src_dir),
            self.dst_dir,
            title_template="Colon: {ordinal}: {title}",
        )

        self.assertEqual(
            self.expected_file(self.dst_dir / "2026" / "2026-12-28-colon.e"),
            dedent("""\
            Title: Colon: 1: Test post

            The most extraordinary thing happend on the way to the Forum.
            """),
        )

    def test_does_not_do_email_folding_sigh(self):
        # Would like the front matter to be Yaml but I think it needs to be RFC 822 …
        (self.src_dir / "2026-12-28-test.md").write_text(dedent("""\
            ---
            title: Test post
            ---

            The most extraordinary thing happend on the way to the Forum. This line is too long but we hope it won’t be folded.
            """))

        call_command("from_mismiy", str(self.src_dir), self.dst_dir)

        self.assertEqual(
            self.expected_file(self.dst_dir / "2026" / "2026-12-28-test.e"),
            dedent("""\
            Title: Test post

            The most extraordinary thing happend on the way to the Forum. This line is too long but we hope it won’t be folded.
            """),
        )

    def expected_file(self, file_path: Path) -> str:
        self.assertTrue(file_path.exists(), f"Expected {file_path=} to exist")
        text = file_path.read_text()
        return text
