Title: Linotak 7: Images in the Atom feed
Topics: atom images linotak

To support RSS readers we generate blog feeds in  the Atom syndication
format (specified in [RFC 4287]). Entries in the feed have a `content` property
containing an HTML version of the entry.

This HTML blob is simplified compared to what is used in the index page, partly
because we can’t assume the CSS and layout we wrap our entries in can be reproduced in the
feed reader app.

The feed is, alas! missing the images used to illustrate the entry. But adding
it to the template `feed_content.html` should be relatively straightforward. All
I need to do is remember the custom tags I devised for doing this …

## Template filters for image representations

Django allows for the creation of [custom template tags and filters], and
Linotak defines a custom filter `representation` for generating the HTML representing
an image at a given size. The filter takes an argument that is a string containing a
*size spec*. For example:

```html
{{location.main_image | representation:"360x240"}}
```

The size spec `360x240` says to scale down the image source to the largest size
that fits inside a 360 px × 240 px box. If the image’s aspect ratio is
not 3:2 then the result will either be shorter than 240 px or narrower than 360 px.

Very oddly proportioned source images may end up absurdly thin or skinny when
scaled in this way, so the size spec can optionally include `min` and `max`
clauses:

```html
{{ locator.main_image | representation:"800x600 min 2:3 max 16:9" }}
```

In this case if the source image were 2:1 (which is wider than 16:9) then part of
the image on the left and right sides is cropped out to make it the correct ratio.
As a consequence of this, the scale factor used to make it fit in the 360 × 240-pixel
box will be larger (it will not be scaled down as much).

So we just need to use this filter in the template used to generate the `content`
property of entries in the Atom feed. Except there is one tiny detail: we need
absolute URLs.

## Providing absolute URLs

As an XML format, Atom permits relative URLs and they should be resolved relative
to the URL of the feed itself. In practice the meticulous bookkeeping required to
keep track of base URLs is too much for most RSS readers, so it is good practice to
use absolute URLs.

The URLs in the representation this filter generates start with the `MEDIA_URL`
setting (we can think of them as inside the `MEDIA_URL` folder, even though
URLs aren’t really folders). If `MEDIA_URL` is a relative URL then so will the
URLs be. And my production server does in fact use relative URLs.

So we would like to have a way to signal to the filter that it include domain names
in the URLs, but this is tricky since filters take a single argument—in this case,
the size spec. But even if we create second filter `representation_with_host` that signals
that we want the full URLs, the implementation of filters does not provide access to the template context
and the `series` object that tells it what the base URL should be.

So I think our only option for doing this would be to create a custom *tag* that
does the same thing as the *filter*. Something like this:

```html
{% image_representation locator.main_image "640x480" with_host=True %}
```

This can reuse most of the code (it is already a separate function).

The existing code uses a template to generate the output HTML, which
uses the `FieldFile` field `url`, which in turn
always returns a relative URL (a path like `/media/i/foo.jpeg`).
We can add a new filter `resolve_url` that takes the base URL as its
argument. Then the code that calls the template just needs to add `base_url`
to the template context and replace

```python
src="{{representation.content.url}}"
```

with

```python
src="{{representation.content.url | resolve_url:base_url}}"
```

The upshot of all this should be that notes that link to sites and have a thumbnail
will show the thumbnail as part of the entry in the Atom feed.


[RFC 4287]: https://www.rfc-editor.org/info/rfc4287/
[custom template tags and filters]: https://docs.djangoproject.com/en/6.1/howto/custom-template-tags/
