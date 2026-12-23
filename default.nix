# The site, built by Hugo with Dart Sass: `nix-build` leaves it in ./result.
let
  pins = import ./npins;
  pkgs = import pins.nixpkgs { };

  # Slim width, unhinted, with ligatures and infinite arrows
  mapleMono = pkgs.fetchzip {
    url = "https://github.com/subframe7536/maple-font/releases/download/v8.0-beta.4/MapleMonoSL-Woff2.zip";
    hash = "sha256-xLaivnUA0FHaadmQpJt8mBuJJiUh72yZME291DmuOOk=";
    stripRoot = false;
  };
in
pkgs.stdenvNoCC.mkDerivation {
  name = "ftvkyo-site";
  src = pkgs.lib.cleanSource ./.;
  nativeBuildInputs = [
    pkgs.dart-sass
    pkgs.hugo
  ];
  buildPhase = ''
    runHook preBuild
    cp ${mapleMono}/MapleMonoSL-{Regular,Bold}.woff2 static/fonts/
    HUGO_CACHEDIR=$TMPDIR/hugo hugo --destination $out
    runHook postBuild
  '';
  dontInstall = true;
}
