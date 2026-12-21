# Vitrail Dot cursor pack

An original Vitrail cursor pack: a small dot with a soft halo, and a thin
outline glyph only where a cursor has something to say (resize chevrons, a
pin, a pencil). The style is inspired by minimal "dot" cursors; every shape was
drawn from scratch as SVG and no artwork from another pack is used.

The sources are **not** in this repository. The SVGs, the builder and the
manifest live in the cursor workshop, `/home/juan/Projects/vitrail-cursors/packs/vitrail-dot`.
This folder only carries the credit; the two installable themes beside it are
generated output.

| Theme | Ink | Halo | Use it on |
|---|---|---|---|
| `VitrailDot-Light` | white | grey `#7e7e7e` | dark backgrounds |
| `VitrailDot-Dark` | black | light grey `#bcbcbc` | light backgrounds |

Each theme has 43 real cursors (the Windows set plus drag, zoom, resize-edge
and corner shapes) and 117 aliases, the standard CSS and legacy Xcursor names,
as relative symlinks. Accents (`#ff6b63`) mark the pointer, "not allowed",
pin, person and busy states. Choosing a theme in **Settings → Fonts → Cursor**
builds the palette-adaptive `vitrail-cursor` layer from it like any other
pack; `install.sh --assets=cursors` copies both themes. The
empty `.vitrail-source` marker keeps the installer from treating this folder
as a theme.

## Rebuilding

From the workshop (needs `python3` and `inkscape`; `magick` is optional for the
previews):

```sh
python3 build.py vitrail-dot --export-to /path/to/vitrail/assets/cursors
```

That replaces `VitrailDot-Light/` and `VitrailDot-Dark/` here. The same build
also writes a Windows version, `.cur` and `.ani` files with an `_install.inf`
for each theme, to the workshop's `dist/windows/`; it is not shipped with
Vitrail.

## Licence

GPL-3.0-only, the same as Vitrail. Copyright © Vitrail contributors.
