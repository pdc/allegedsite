Title: Linotak 6: New UI for filtering with a combination of tags
Topics: tags linotak

Improving the UI for filtering combinations of tags.


## Where we are

The posts on Linotak have tags—entered as hashtags—and these are displayed
underneath the note in the index page. The tag is a link to an index of notes with
that tag.
For example, a note about a resource links to [`/tagged/resource/`].
It lists notes tagged with this tag. You can filter for a combination of tags
by clicking on the tag links on this page, ending up on pages like
[`/tagged/colour+resource/`].

The URL scheme allows for *excluding* tags as well. For example, [`/tagged/resource-colour/`]
has notes tagged `resource` but not `colour`. But there is no UI for discovering this.

We also have no top-level search-for-tag or tag-cloud or list of tags. So if
a reader wants to filter by `resource` they need to have already found a note
with that gag.

So two missing features might be described like this:

A. As a reader, I want a UI to discover valid  tags and filter by them, so that I can
use tags to search without having found a tagged note in advance.

B. As a reader, I want a UI for adding excluded tags to the filter and bookmarking
it, so that I can avoid discovering notes with those topics.

As a cross-cutting requirement, we want to avoid the user choosing tags that
do not match any documents, since there is nothing so disappointing as a list
with nothing in it.

This post is about feature B.

## The list of narrowing tags

Given I have already chosen the `anime` tag, it only makes sense to suggest
tags from notes that are also tagged `anime`. So if a hypothetical series has 132 notes tagged
`anime`, of which 47 are also tagged `kaiju`, then adding this tag will
reduce the number of notes matched, *narrowing* the search. This will apply
whether we add `kaiju` to the includes or the excludes list: if I have selected `anime` then `kaiju`
also makes sense as a negative tag (anime not featuring kaiju). Similarly if
I were showing the list tagged `-anime` (no anime) then it still makes sense
to add `kaiju` (to see notes related to kaiju that are not about anime).

The SQL for this query is a little elaborate, but thanks to Django’s queryset
features it is relatively easy to specify (once I had worked it out). To make
it easier to unit-test this I added the query
as an extra method for the `TagFilter` class:

```python
def narrowings(self, tags: QuerySet, notes: QuerySet) -> QuerySet:
    tags = tags.filter(occurrence__in=self.apply(notes))
    if self.included:
        tags = tags.exclude(name__in=self.included)
    if self.excluded:
        tags = tags.exclude(name__in=self.excluded)
    tags = tags.annotate(Count("occurrence"))
    return tags.order_by("-occurrence__count", "name")
```

This method further annotates the tags with the number of matching notes.

## Using them in a template

Each tag suggested as a narrowing needs to link to the page that list notes filtered
by the new combination of tags. That sounds a bit complicated to implement.
Luckily I found that past me had already implemented it as [custom template tags and filters]!

So given a list of `Tag` instances called `narrowings`, the list of links comes
from a template fragment like this:

```html
{% for narrowing in narrowings %}
<li>
    <a href="{% note_list_url tag_filter=tag_filter|with_excluded:narrowing %}">{{narrowing.label}}
        {% blocktranslate count note_count=narrowing.occurrence__count %}
            ({{note_count}} note)
        {% plural %}
            ({{note_count}} notes)
        {% endblocktranslate %}
    </a>
</li>
{% endfor %}
```

The `with_excluded` template filter takes a an existing tag filter—in this case
the one for the page— and returns a new tag filter
with the additional tag. This is used by the `note_list_url` template tag to generate
the correct URLs.

## User interface for choosing tags

So you are on a index page for some combination of tags. What sort of UI do we
want for changing that selection?

There are a lot of options for (1) selecting the tags and (2) introducing the
selection UI.

Addressing part (1) first:
For a reasonable number of tags—into the dozens—a simple list is perfectly
fine, and the simplest to use. The reader is not required to guess tags and type
them in or anything fussy. They can use the usual search-in-page feature of
the browser if they want to guess the name of a tag.

For a really long list a `select` element uses less space and requires less
scrolling overall. The native widget for a `select` element is amazingly efficient
and allows rapid scrolling through hundreds of entries.
On a computer with a keyboard you can use the keyboard to
skip to a tag by name, although that feature is, alas! a little bit obscure.

The third option is a text box into which the reader starts typing tag names.
A drop-down menu offers suggestions based on what the user has typed so far.
This is useful when the number of tags is too large to scroll.
For several thousand tags this can use the [`datalist` feature] to embed the
suggestions in the page and let the browser do the heavy lifting.
I am guessing that 10,000 tags—ten times the number of tags we currently have
on [pdc.ooble.uk]—would be less than a megabyte of HTML. Which is not that
much by modern standards.

Beyond say 10,000 tags, we would have a textbox with
a debounced event handler making backend calls to get the filtered list. This
means the complete list of tags need not be embedded in the page.

There are nifty ways to do all of these in HTML. The [HTMX] library makes it
surprisingly easy to do the debounced list thing using an existing server-side HTML template.

On many pages the selection of tags means the number of narrowings (new tags to add)
is very short. On the other hand the start page for searching by tags needs to
allow access to the full list. It might make sense to use a plain list for the
single-page case and something more elaborate for the start page. We could
also consider varying the UI on a basis according to the number of tags.
Although having the UI change page-to-page might be confusing.

## How the user interface is revealed

Now for part (2), how the UI is accessed.

The current arrangement is that the
list of tags is presented at the top of the page as a heading that doubles as
a UI for widening the search by removing tags from the list. The way to narrow
the search is to click on a tag in one of the notes listed on the page.
The thing is, this is pretty fast. The pages are small and load quickly. On my
unspectacular home WiFi they are close to instant. At mobile data speeds you can
see them update but it is still a fraction of a second. It would be hard to improve
on that, other than optimizing the backend to deliver pages faster still.

What is missing from this UI is a way to exclude a tag rather than include it.
But we can make a case for that being a separate, unusual, operation that can
have its own special interface. Tumblr, for example, has excluding tags buried
in user preferences whereas searching by tag is a top-level tab. We do not have
a user preferences page; what we can offer instead is a way to find and bookmark the
index page with those tags excluded. And this might as well be part of the
search-by-tag interface.

![Prototype layout](hero)

Here is a prototype of the layout for the large-scale search-by-tag interface.
On the starting search page the top section would be omitted and the lists in the
second section would be quite long. If we allow this UI to be linked to from normal
index pages, it will have the tags for that page in the top part and shorter
lists of narrowings in the second part.

By using checkbox widgets we allow for the user to select or unselect multiple tags.
The Submit button goes to a page that rearranges the submitted tags in to the
correct URL.

The alternative to this is to make the tags all be links the corresponding tagged
index page. This would only allow adding or removing one tag at a time, but
that is probably the most common case, and it also gives instant feedback on
the effect of adding or removing the one tag. The counter argument is that this
new view is for handling the oddball cases, and wanting to exclude multiple tags
in one go is plausible. The quick case is already taken care of by the existing links.

So how to deliver this new form?

1. Include it in every list page, possibly hidden in a `detals`/`summary` at the
  top of the page.
2. Use a `dialog` element triggered by a button in the top bar of the page (next
  to the plus button). This could be loaded on demand with HTMX.
3. Use an entirely separate page, linked to by a button in the top bar, with
  some kind of view transition to sell the idea it is a popover rather than a page.

After some experiment with the first two approaches, we have settled on using
a separate web page as the user interface. This has the advantage that it works
on mobile just as well as on a large screen.

## Changes

The filtered index pages now have a link labelled ‘Change filter …’ that switches
to the page for editing he filter. This page shows the existing tags and the
potential narrowings for this filter. Clicking the Change Filter button redirects
to the filtered index page for that combination of tags.



[custom template tags and filters]: https://docs.djangoproject.com/en/6.1/howto/custom-template-tags/
[HTMX]: https://htmx.org
[`datalist` feature]: https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/datalist
[pdc.ooble.uk]: https://pdc.ooble.uk/
[`/tagged/resource/`]: https://pdc.ooble.uk/tagged/resource/
[`/tagged/colour+resource/`]: https://pdc.ooble.uk/tagged/colour+resource/
[`/tagged/resource-colour/`]: https://pdc.ooble.uk/tagged/resource-colour/
[Building Websites With LLMS]: https://blog.jim-nielsen.com/2025/lots-of-little-html-pages/
