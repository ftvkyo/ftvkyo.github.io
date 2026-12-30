# ftvkyo.github.io sources

Sources of my website, hosted at [tangled.org/rei.gay/ftvkyo.me](https://tangled.org/rei.gay/ftvkyo.me) and mirrored to GitHub.
`nix-build` builds it into `./result`.
On every push to `main`, the spindle at spindle.rei.gay publishes it to the `gh-pages` branch, which GitHub Pages serves (`.tangled/workflows/`).

## Writing

`nix-shell` has the tools and the fonts, and in it:

- `just dev` shows the site at `localhost:1313`, drafts included, and follows every change until Ctrl+C
- `just build` builds it into `public/`, faster than `nix-build` after the first time

Both pass what follows on to Hugo.

Changes appear in place, without a reload; with `just dev --navigateToChanged`, the browser also goes to the page that changed.
Alt+click on a paragraph opens it in Emacs, if its server runs.

A mistake says what it is and where, and goes away once it is fixed:

- in a diagram, in an image, in maths, in a link inside the site or in raw HTML, it shows up in its place on the page, and fails a build
- in front matter, a shortcode, a template or a style, it stops Hugo, and shows up above the last good page

### Languages

`post.md` is in English, `post.ru.md` in Russian, and `post.tok.md` in toki pona.
Posts link to their translations, and the menu leads to the English page where there is no other.
Every page can change the language at the top, which leads to the home page where there is no translation.
What the site itself says is in `i18n/`, and the format of dates in `config.toml`.

Toki pona is written in Latin letters, and Rei Hand Pona draws them as sitelen pona:

- A sentence is a line, without a full stop: lines stay as they are
- `[sona olin nasin jan ala]` is a name in a cartouche, read by the first letters of its words
- `pi(ilo sona)` stretches pi under the words
- `<span lang="en">Edinburgh</span>` keeps words of another language in letters

The letters are also above the glyphs, and the switch at the top hides them: on these pages, it is about that instead of the font.
Feeds have only the letters, as their readers do not have the font.

In a post in another language, `<span lang="tok">toki pona</span>` is in glyphs.

### Diagrams

`diagrams.py` draws the diagrams in posts with [typst](https://typst.app) and [fletcher](https://typst.app/universe/package/fletcher).

````md
```diagram {alt="The laptop syncs with the server, which is backed up" caption="My network"}
#flow(
  (
    ("laptop", "server"),
    (none,     "backup"),
  ),
  (
    laptop: (purple, "my laptop", "in a cafe"),
    server: (pink, "a server", "always on"),
    backup: (soft, "backups", "every night"),
  ),
  edge("laptop <-> server", "sync", hue: purple),
  edge("server --> backup"),
  group(pink, "at home", "server", "backup"),
)
```
````

- `alt` is for those who cannot see the diagram, and `caption` is optional
- `assets/diagram/flow.typ` explains `flow`, `edge` and `group`
- `assets/diagram/theme.typ` has the colours and the type
- In a post in toki pona, what `flow` writes by hand is in glyphs, and its small text in letters
  - `pona(13)[toki pona]` is in glyphs in a post in any language
- Any other typst works in the block too

### Charts

A `chart` block is the same, but with [gribouille](https://m.canouil.dev/gribouille) for charts instead of `flow.typ`.

````md
```chart {alt="Hours spent per month: the garden takes over from the workshop in spring"}
#let places = ("garden", "workshop")
#let hours = (
  (month: "Feb", garden: 1,  workshop: 9),
  (month: "Mar", garden: 6,  workshop: 4),
  (month: "Apr", garden: 11, workshop: 2),
)
#plot(
  data: pivot-longer(hours, places, names-to: "place", values-to: "hours"),
  mapping: aes(x: "month", y: "hours", fill: "place"),
  layers: (geom-col(position: "stack", width: 0.6),),
  scales: scales(
    x: scale-discrete(limits: hours.map(row => row.month)),
    fill: scale-discrete(limits: places),
  ),
  labels: labels(x: none, fill: none),
)
```
````

- Names are sorted by the alphabet, on an axis and for the colours, unless `limits` has them in order
- Bars of one month cover each other without `position: "stack"`
- Larger data goes to `assets/diagram/data/`: `data: csv("/data/walks.csv", row-type: dictionary)`, or `json`
  - all in a CSV is text, so numbers need `aes(y: as-numeric("km"))`
- `assets/diagram/chart.typ` has the style, and `breaks-months` for an axis with dates

### Images

An image goes in `assets/img/<path of the page>/`, and in the page:

```md
{{< figure src=`desk.webp` caption=`My desk` >}}
```

`caption` can have markdown, and is also the text for those who can't see the image, unless `alt` says something else.
Photos get their size and their smaller files from the build, so they can be as large as the camera made them.

A click on an image, a diagram or a chart enlarges it, with its caption below.
A click on it there zooms in and out, and a click beside it, the cross or Esc closes it; this much works without scripts.
`assets/js/viewer.js` adds the steps to the previous and the next one, by buttons and arrow keys, and zooming by two fingers or Ctrl and the wheel.

Figures inside a `row` are side by side on wide screens, all of the same height:

```md
{{< row >}}
{{< figure src=`desk.webp` caption=`My desk` >}}
{{< figure src=`chair.webp` caption=`My chair` >}}
{{< /row >}}
```

## SVG optimization

Using tool [`svgo`](https://github.com/svg/svgo).

```sh
svgo -r -f static
svgo -r -f assets/img
svgo -r -f layouts/partials/icon
```

## Convertion to WebP

```sh
cwebp "FILENAME.jpg" -o "FILENAME.webp" -q 80 -m 6

# Bulk:
for i in ./*.jpg ; do cwebp "$i" -o "${i/.jpg/.webp}" -q 80 -m 6 ; done
```

## Photos with a location

Phones write the place where a photo was taken into its file, and this repository is public.
A build fails on every image in `assets/` and `content/` that has a location; `hugo server` lists them on the home page, and shows each one where it is used.

Using tool [`exiftool`](https://exiftool.org/).

List the photos that have a location, without showing it:

```sh
exiftool -q -r -if '$gpslatitude or $gpslongitude' -p '$directory/$filename' assets content static
```

Remove the location from a photo; its pixels and orientation stay as they are:

```sh
exiftool "-gps*=" -overwrite_original FILE
```

If such a photo is already pushed, it also has to leave the history.
This rewrites all commits since the photo, and keeps their authors, dates and messages:

```sh
nix-shell -p exiftool git-filter-repo
origin=$(git remote get-url origin)
git clone "$origin" ../ftvkyo.me-clean
cd ../ftvkyo.me-clean
git filter-repo --blob-callback '
  import subprocess
  if blob.data[:3] == b"\xff\xd8\xff" or blob.data[1:4] == b"PNG" or blob.data[8:12] == b"WEBP":
    clean = subprocess.run(
      ["exiftool", "-q", "-if", "$gpslatitude or $gpslongitude", "-gps*=", "-o", "-", "-"],
      input=blob.data, capture_output=True,
    ).stdout
    blob.data = clean or blob.data
'
git push --force --all "$origin"
```

Then `git fetch` and `git reset --hard origin/main` in every other clone: a push from an old one brings the photo back.
GitHub still shows the old commits to those who know their hashes, until its support removes them.
