Title: Mismiy 32: Release 0.3.0
Topics: codeberg pypi release mismiy

A bit of project change since the summer:

- The code [is now hosted on] [Codeberg], a German code forge
  (think GitHub, except run by a democratic non-profit organization); and
- [Releases are published on] [PyPI].

The advantage of the latter should be that we can simplify the
instructions for using this software, since it can be run with `pipx`
or `uv` in the usual way.

The main changes to the code itself are more support for working
with Mismiy pages with other Markdown-savvy editors and viewers:

- The front matter can now be [bracketed by triple-dashes], this
  being a common formatting convention with several Markdown
  editors and viewers; and
- Links between pages can [use the Makrdown file names] (ending in
  `.md` or `.markdown`) in the link URLs, and this will be automatically
  switched for `.html` when converted.

This should make it possible to use a wider variety of software to
maintain your Mismiy pages.




[Codeberg]: https://codeberg.org/
[PyPI]: https://pypi.org/
[is now hosted on]: 2026-11-11-codeberg.md
[Releases are published on]: 2026-11-28-pypi.md
[bracketed by triple-dashes]: 2026-08-16-dashdashdash.md
[use the Makrdown file names]: 2026-11-22-strip-md.md

<small>Originally posted to [mismiy.dev](https://mismiy.dev/2026-11-29-release-030).</small>
