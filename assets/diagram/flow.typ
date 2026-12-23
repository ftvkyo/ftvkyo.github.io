// Boxes joined by links: a grid of names, then what each box says, then the links.
//
//   #flow(
//     (
//       ("laptop", "server"),
//       (none,     "backup"),
//     ),
//     (
//       laptop: (purple, "my laptop", "in a cafe"),
//       server: (pink, "a server", "always on"),
//       backup: (soft, hand(17)[backups]),
//     ),
//     edge("laptop <-> server", "sync", hue: purple),
//     edge("server --> backup"),
//     group(pink, "at home", "server", "backup"),
//   )

#import "theme.typ": *
#import "@preview/fletcher:0.6.0"


///////////
// Boxes //
///////////

// Lines of small text under a title; content instead of a string keeps its own style
#let words(title, ..lines) = pad(x: 3pt, {
  set align(center)
  if type(title) == str { hand(13, title) } else { title }
  if lines.pos() != () {
    v(10pt, weak: true)
    stack(spacing: 5pt, ..lines.pos().map(l => if type(l) == str { prose(9.5, l) } else { l }))
  }
})

// Without a hue, the content stands there without a box
#let place-box(position, name, hue, ..text) = fletcher.node(
  position, words(..text), name: label(name),
  ..if hue == none { (stroke: none, fill: none, inset: 0pt) } else { (stroke: 1pt + hue, width: "cell") },
)


//////////////////////
// Links and groups //
//////////////////////

// `path` is names with arrows between them: -> or <->, - without heads, --> dashed.
// After the label come options of fletcher's edge:
//
// - `bend: 30deg` or `corner: "|-"` to go around something, `shift: 5pt` to run beside another link
// - `label-side: top` to put the label beside the link, `label-pos: 30%` to move it along
#let edge(path, ..text, hue: soft, label-side: center) = {
  let parts = path.split()
  ((names: parts.chunks(2).map(array.first)),)
  for i in range(0, parts.len() - 2, step: 2) {
    let (from, marks, to) = parts.slice(i, i + 3)
    fletcher.edge(
      label(from), marks, label(to), stroke: hue, label-side: label-side, label-fill: back,
      ..text.pos().map(t => prose(9.5, t)), ..text.named(),
    )
  }
}

// A dotted line around boxes, with a title on it; `pad` leaves room, such as for a group inside
#let group(hue, title, ..names, pad: 20pt) = {
  ((names: names.pos()),)
  let title = if type(title) == str { hand(12, title.replace(" ", sym.space.nobreak), fill: hue) } else { title }
  fletcher.node(
    enclose: names.pos().map(label),
    align(top + left, move(dx: 14pt - pad, dy: -pad - 6pt, box(fill: back, inset: (x: 5pt), title))),
    stroke: (paint: hue, dash: "dotted"), fill: none, inset: pad, corner-radius: 8pt,
  )
}


/////////////
// Diagram //
/////////////

// A row with fewer names than the longest one is centred; none keeps a place empty.
// `gap` is the space between columns and between rows.
#let flow(rows, boxes, ..links, gap: (56pt, 48pt)) = {
  let missing = boxes.keys().filter(name => name not in rows.flatten())
  assert(missing == (), message: "not in the grid: " + missing.join(", "))

  // Links and groups bring the names they use, next to what fletcher draws
  let parts = links.pos().flatten()
  for name in parts.filter(part => type(part) == dictionary).map(part => part.names).flatten() {
    assert(name in boxes, message: "no box named " + name)
  }

  let columns = calc.max(..rows.map(array.len))
  fletcher.diagram(
    node-fill: card, node-corner-radius: 5pt, node-inset: 9pt, node-outset: 4pt,
    edge-stroke: 1.2pt + soft, edge-corner-radius: 8pt,
    spacing: gap,
    for (y, row) in rows.enumerate() {
      for (x, name) in row.enumerate() {
        if name != none { place-box((x + (columns - row.len()) / 2, y), name, ..boxes.at(name)) }
      }
    },
    parts.filter(part => type(part) != dictionary), ..links.named(),
  )
}
