Title: About the Mismiy & Linotak reposts
Topics: mismiy meta

This entry is a bit timey-wimey. Today (2026-12-28) I have started reposting
my Mismiy and Linotak build logs to this blog, on the grounds that earlier side projects have
been posted here so they might as well be. Part of the reason for this is to make
my blog for 2025 and most of 2026 look a little less neglected. As a result,
the Mismiy articles older than this one are actually all being added today.

## Conversion

As noted in the [reposted post immediately before this one],
although since April 2004 the nameless software that runs this blog is based on entries that are
Markdown text with some metadata added as front matter, its format is different
in details. Posts start with an [RFC-822]-style heading, like this:

    Title: About the Mismiy reposts
    Topics: mismiy meta

    This entry is a bit timey-wimey. Today (2026-12-28) I have started

This differs from Mismiy’s format, which, like the emerging standards, uses
Yaml bracketed by triple-dashes, and would look like this:

    ---
    title: 'About the Mismiy reposts'
    tags:
        - mismiy
        - meta
    ---

    This entry is a bit timey-wimey. Today (2026-12-28) I have started

The Yaml format allows quotes around the values; RFC-822 does not.

The second annoying difference is the Alleged blog software uses the old `python-markdown`
package, which means some [CommonMark] conventions were not supported—such
as the extremely commonly used ` ``` ` … ` ``` ` notation for code blocks!

## What do

The  `python-markdown` processor has extensions to add fenced code blocks and tables,
with a bunch of syntax options that include the one I have used.  This means
replacing the processor entirely is not required and neither do I need to edit
all the posts to use the older syntax.

This means that it is fairly straightforward to create a [custom management command]
to create a Mismiy `Source` object, iterate over its pages, and write blog entry files.
It has the following optional options:

Option | Argument | Effect
--- | --- | ---
`--title-template`, `-t` | str | Rewrite the titles of posts. I use this to add the project name to the start.
`--colophon-template`, `-c` | str | Add a paragraph to the end of the post. I use this to point to the proginal blog, if any.
`--extra-tags`, `-e` | str | Comma-separated list of tags to add to each post.


The two required positional arguments are

1.  Source directory; usually a `posts` directory in a Mismiy project.
2. Target directory; usually a subset of the `content` directory.

The templates mentioned above are just Python format strings with `{…}` placeholders.
For example, a title template can add a prefix and an ordinal number to the title:

```
"Mismiy {ordinal}: {title}"
```

The colophon is a Markdown fragment to append to the post. As an example,

```
<small>Originally posted to [mismiy.dev](https://mismiy.dev/{name}).</small>
```

## Future changes

The management command does not yet do anything with figures. These will just
become broken-image icons. Some clever faffing about with the Markdown part
of the source post will be required. The Mismiy blog does not use many images
so this is not a high priority.

There are some improvements I could make to Mismiy to make it more convenient to use it
as a library for this sort of thing. When I have released these changes I can
look at whether the code of the conversion script  can be simplified.


[reposted post immediately before this one]: /pdc/2026/12/27.html
[RFC-822]: https://www.rfc-editor.org/info/rfc5322/
[CommonMark]: https://commonmark.org

[custom management command]: https://docs.djangoproject.com/en/6.1/howto/custom-management-commands/
