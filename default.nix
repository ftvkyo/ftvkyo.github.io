# The site, built by Hugo with Dart Sass: `nix-build` leaves it in ./result.
# `nix-shell` has the same tools and fonts.
let
  pins = import ./npins;
  pkgs = import pins.nixpkgs { };

  # Slim width, unhinted, with ligatures and infinite arrows
  mapleMono = pkgs.fetchzip {
    url = "https://github.com/subframe7536/maple-font/releases/download/v8.0-beta.4/MapleMonoSL-Woff2.zip";
    hash = "sha256-xLaivnUA0FHaadmQpJt8mBuJJiUh72yZME291DmuOOk=";
    stripRoot = false;
  };

  # Montserrat without the glyphs for other languages, which are most of it.
  # U+275 is an IPA letter that one of the posts uses.
  fonts = pkgs.runCommand "ftvkyo-fonts" {
    nativeBuildInputs = [
      pkgs.python3Packages.brotli
      pkgs.python3Packages.fonttools
    ];
    latin = "U+0-17F,U+275";
    cyrillic = "U+301,U+400-45F,U+490-491,U+2116";
    symbols = "U+2000-206F,U+20AC,U+2122,U+2190-2193,U+2212";
  } ''
    mkdir -p $out/fonts
    cp ${mapleMono}/MapleMonoSL-{Regular,Bold}.woff2 $out/fonts/
    for style in Regular Bold Italic; do
      pyftsubset ${pkgs.montserrat}/share/fonts/woff2/Montserrat-$style.woff2 \
        --unicodes=$latin,$cyrillic,$symbols \
        --no-hinting --flavor=woff2 --output-file=$out/fonts/Montserrat-$style.woff2
    done
  '';

  typstPackage = name: version: hash: {
    name = "preview/${name}/${version}";
    path = pkgs.fetchzip {
      url = "https://packages.typst.org/preview/${name}-${version}.tar.gz";
      inherit hash;
      stripRoot = false;
    };
  };

  # Fletcher and gribouille, for the diagrams and charts in posts, and what they import
  typstPackages = pkgs.linkFarm "ftvkyo-typst-packages" [
    (typstPackage "fletcher" "0.6.0" "sha256-W4+ZdlAuyoyzr87tNdPY5YRmPJ59q44ySnPd1XBU1yE=")
    (typstPackage "gribouille" "0.11.0" "sha256-zetz7WbtrEFRRfEsqTohPKBIq3dmpp/H8IeOqR1drbI=")
    (typstPackage "cetz" "0.5.3" "sha256-cf4LM+22YtYsi78zoXKCbbwbUdWUhXti2gExEJQJf2Y=")
    (typstPackage "oxifmt" "1.0.0" "sha256-RtGKdyiX2kJbUjChPohSGNeYOKVlI2VM0k1uFaEqDC8=")
  ];
in
pkgs.stdenvNoCC.mkDerivation {
  name = "ftvkyo-site";
  src = pkgs.lib.cleanSource ./.;
  nativeBuildInputs = [
    pkgs.dart-sass
    pkgs.hugo
    pkgs.python3
    pkgs.typst
  ];
  # Hugo adds this directory to static/
  HUGO_STATICDIR1 = fonts;
  TYPST_FONT_PATHS = "${pkgs.montserrat}/share/fonts/otf:${./static/fonts}";
  TYPST_IGNORE_SYSTEM_FONTS = "true";
  TYPST_PACKAGE_PATH = typstPackages;
  buildPhase = ''
    runHook preBuild
    python3 diagrams.py hugo --destination $out
    runHook postBuild
  '';
  dontInstall = true;
}
