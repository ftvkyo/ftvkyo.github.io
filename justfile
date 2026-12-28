# Run these inside `nix-shell`, which has the tools and the fonts.

_default:
    @just --list

# Show the site at localhost:1313, drafts included, and follow every change
dev *ARGS:
    python3 diagrams.py hugo server -DF {{ ARGS }}

# Build the site into public/
build *ARGS:
    python3 diagrams.py hugo --cleanDestinationDir {{ ARGS }}
