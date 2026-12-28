from pathlib import Path
from typing import cast

from django.core.management.base import BaseCommand
from mismiy.loader import Source


class Command(BaseCommand):
    help = "Copies posts from a Mismiy source."

    def add_arguments(self, parser):
        parser.add_argument(
            "--title-template",
            "-t",
            help="Template for rearranging the title of each post.",
        )
        parser.add_argument(
            "--colophon-template",
            "-c",
            help="Template for paragraph added to the end of each post.",
        )
        parser.add_argument(
            "--extra-tags",
            "-e",
            help="Comma-separeated list of extra tags.",
        )
        parser.add_argument("source", help="Directory containing Markdown posts.")
        parser.add_argument("out", help="Directory to write files in to.")
        return super().add_arguments(parser)

    def handle(self, *args, **options):
        source = Source(Path(options["source"]))
        for page in source.pages():
            # The Mismiy convention is `yyyy-mm-dd-blah.md`
            # The Alleged convention is `yyyy/yyyy-mm-dd-blah.e`
            year = page.meta["published"].year
            dest_dir = Path(options["out"]) / str(year)
            dest_dir.mkdir(exist_ok=True)

            title = page.meta["title"]
            if template := options["title_template"]:
                title = cast(str, template).format(**page.meta)

            # Mismiy tags are words separated by spaces.
            # Alleged tags are kebab-case.
            tags = [t.lower().replace(" ", "-") for t in page.meta.get("tags", [])]
            if extra_tags := options["extra_tags"]:
                tags += extra_tags.split(",")

            body = page.body.lstrip("\n")
            if template := options["colophon_template"]:
                colophon = template.format(name=page.name, **page.meta)
                body += f"\n{colophon}\n"

            with open(dest_dir / f"{page.name}.e", "w", encoding="UTF-8") as f:
                # Alleged entries are in a sort of RFC 822 format.
                # I was using the Python EmailMessage object but it adds too much boilerplate code.
                f.write(f"Title: {title}\n")
                if tags:
                    f.write(f'Topics: {" ".join(tags)}\n')
                f.write("\n")
                f.write(body)
