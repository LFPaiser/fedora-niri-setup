# Tasks: bat-italic-text

## 1. Config
- [x] 1.1 In `dotfiles/config/bat/config`, after `--style=numbers,changes,header`, add a comment line (the Umbra theme italicises comments and `this`/`self`, and bat drops italics unless this flag is set), then `--italic-text=always`

## 2. Verification
- [x] 2.1 With the repo's bat files in a temp dir (`BAT_CONFIG_DIR=<tmp>`, `BAT_CACHE_PATH=<tmp>/cache`, copy `dotfiles/config/bat/config` and `themes/`, then `bat cache --build`), run `printf '# hi\n' > <tmp>/t.sh; bat --color=always --style=plain <tmp>/t.sh | cat -v`. The output must be `^[[3;38;2;230;214;198m#^[[0m^[[3;38;2;143;106;144m hi^[[0m`: the `#` italic in the Umbra punctuation colour `#e6d6c6`, the comment text italic in `#8f6a90`. Then run `bat --no-config --theme=Umbra --color=always --style=plain <tmp>/t.sh | cat -v` (same env); it must give the same colours with no `3;`. `--no-config` is needed because bat refuses `--italic-text=never` on the command line once the config sets it
- [x] 2.2 `orca-lc gate` passes
