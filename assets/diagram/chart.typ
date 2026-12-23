// Charts: gribouille in the colours and type of the site.
// https://m.canouil.dev/gribouille describes everything but `hues`, `site` and `breaks-months`.
//
//   #plot(
//     data: (
//       (day: "2026-01-10", books: 1),
//       (day: "2026-02-21", books: 3),
//       (day: "2026-04-02", books: 4),
//     ),
//     mapping: aes(x: "day", y: "books"),
//     layers: (geom-line(),),
//     scales: scales(x: scale-date(breaks: breaks-months(), date-format: "[month repr:short]")),
//     labels: labels(x: none, y: "books read"),
//   )

#import "theme.typ": *
#import "@preview/gribouille:0.11.0": *


///////////
// Style //
///////////

// For series, in an order whose neighbours stay apart with colour blindness
#let hues = (pink, rgb("#a8488d"), rgb("#c5953b"), rgb("#2677b2"), rgb("#549957"), purple)

// Takes what gribouille's `theme` takes, to change a part of it for one chart
#let site = {
  let written = element-text(font: "Rei Hand", size: 15pt, colour: ink)
  theme.with(
    ink: soft, paper: back, accent: pink, palette: hues,
    text: element-text(font: "Montserrat", size: 11pt, colour: soft),
    plot-title: written, axis-title: written, legend-title: written, legend-text: written, strip-text: written,
    plot-background: element-blank(), panel-background: element-blank(), legend-background: element-blank(),
    panel-grid: element-line(colour: grey(30)), axis-line: element-blank(), axis-ticks: element-blank(),
    geom: element-geom(ink: pink, linewidth: 1.5pt),
  )
}

// A phone shrinks a chart to its screen: a wider one has text too small to read there
#let plot = plot.with(theme: site(), width: 13cm, height: 6.5cm)


///////////
// Dates //
///////////

// Breaks for `scale-date` at the first day of every month, or of every `step` months
#let breaks-months(step: 1) = days => {
  // Where gribouille counts days from
  let epoch = datetime(year: 2000, month: 1, day: 1)
  let month(day) = {
    let date = epoch + duration(days: int(day))
    date.year() * 12 + date.month() - 1
  }

  range(month(calc.min(..days)), month(calc.max(..days)) + 1)
    .filter(m => calc.rem(m, step) == 0)
    .map(m => datetime(year: calc.quo(m, 12), month: calc.rem(m, 12) + 1, day: 1) - epoch)
    .map(duration.days)
}
