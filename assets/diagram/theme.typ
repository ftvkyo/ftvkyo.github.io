// The colours and type of the site, for the diagrams in posts


////////////
// Colour //
////////////

// As RGB, since only browsers know oklch in an SVG
#let pink = rgb(oklch(70%, 0.11, 20deg))
#let purple = rgb(oklch(70%, 0.11, 280deg))

#let grey(level) = {
  let dark = color.hsl(270deg, 15%, 5%)
  let light = color.hsl(0deg, 0%, 95%)
  color.mix((light, level * 1%), (dark, (100 - level) * 1%), space: rgb)
}

#let ink = grey(100)
#let soft = grey(70)
#let card = grey(20)
// The background of a figure
#let back = grey(10)


//////////
// Type //
//////////

// Rei Hand is small for its size, which the site evens out with the same factor
#let hand(size, body, fill: ink, weight: "regular") = text(
  font: "Rei Hand", size: size * 1.5pt, fill: fill, weight: weight, bottom-edge: -0.14em, body,
)
#let prose(size, body, fill: soft, weight: "regular") = text(
  font: "Montserrat", size: size * 1pt, fill: fill, weight: weight, body,
)
