# Tasks: labels-repo-ci

## 1. Label file
- [x] 1.1 `.github/labels.yml`: change `- name: area:ci` to `- name: area:repo-ci`; leave its color and description unchanged

## 2. Verify
- [x] 2.1 `git grep -nw 'area:ci' -- .github` finds nothing; `git grep -n 'area:repo-ci' -- .github/labels.yml` finds the one entry
- [x] 2.2 `python3 -c 'import yaml; yaml.safe_load(open(".github/labels.yml"))'` parses (or check by eye if PyYAML is missing)
- [x] 2.3 Every `area:` name in `labels.yml` that is on GitHub matches a `gh label list` name, `area:repo-ci` included
- [x] 2.4 Run the Orca gate (`orca-lc gate`)
