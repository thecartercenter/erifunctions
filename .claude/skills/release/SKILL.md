---
name: release
description: Cut an erifunctions release, from dev to main with a tag and a GitHub release. Use when asked to "release", "cut a release", "ship dev to main" or "tag a new version" of erifunctions.
---

# Release erifunctions

A release takes everything merged to `dev` since the last tag to `main`, tags it `v{version}` and
publishes a GitHub release. Users who install with `install_github()` or pin a tag in `renv` get the
change only after this. Work in bash from a clean clone of this repo, with R and `gh` set up.

**The merge to `main` needs the person's go-ahead.** Do steps 1 to 5 on your own, then stop at step
6 and ask. Do not merge, tag or publish before they say yes.

## 1. Check there is something to release

```bash
git fetch origin --tags
last=$(git describe --tags --abbrev=0 origin/main)
git log --oneline --no-merges "$last"..origin/dev
gh pr list --state merged --base dev --search "merged:>=$(git log -1 --format=%cs "$last")" \
  --json number,title,mergedAt
```

No commits since the last tag means no release. Note the PRs and the issues they fix. You need
them for the NEWS entry and the release notes.

Choose the version. Use the patch number (0.9.55 to 0.9.56) for fixes and additions that change
no existing behaviour. Use the minor number for a phase release or a change users must act on.

## 2. Make a release branch from dev

```bash
git switch -c release/<version> origin/dev
git merge --no-edit origin/main
```

`main` requires branches to be up to date with it before they merge. The `origin/main` merge brings
in the merge commits of earlier releases and changes no files. Stop if it reports a conflict.
That means a change was made on `main` directly, so ask before going on.

## 3. Write NEWS.md

Under `# erifunctions (development version)`, add a `##` section for each user-facing change since
the last tag, naming the issue: what changed and what the user does differently, in plain words.
Leave out internal changes such as CI, tests, renv and docs that users never see, unless they change
what a user has to do. Some changes already have a section, written when their PR merged. Check
those still read correctly.

## 4. Bump the version

```bash
Rscript tools/bump_version.R <version>
```

This one command updates `DESCRIPTION`, renames the NEWS development heading to
`# erifunctions <version>` and updates the README `**Version:**` line. Never edit the three by
hand: `tests/testthat/test-version-consistency.R` fails when they disagree.

## 5. Check, commit and open the PR

```r
devtools::document()   # should change nothing; if it does, commit the regenerated files
devtools::test()
devtools::check()      # 0 errors, 0 warnings
```

```bash
git add DESCRIPTION NEWS.md README.md
git commit -m "Release <version>"
git push -u origin release/<version>
gh pr create --base main --head release/<version> --title "Release <version>" --body "<body>"
```

The PR body lists the changes with their issues (`Closes #n` for each issue fixed since the last
tag, because issues fixed on `dev` close only when the fix reaches `main`) and the check results.
Wait for every required check on the PR to pass:

```bash
gh pr checks <pr> --watch --interval 60
```

## 6. Ask before merging

Show the person the version, a short summary of the release notes and the green checks. Ask: merge
and tag, or stop. Wait for their answer.

## 7. Merge, tag and publish

```bash
gh pr merge <pr> --merge          # a merge commit, never squash: see below
git fetch origin
git tag -a v<version> origin/main -m "erifunctions <version>"
git push origin v<version>
gh release create v<version> --title "erifunctions <version>" --notes-file <notes.md> --verify-tag
```

The release notes are the version's section of `NEWS.md` without its `#` heading.

## 8. Bring dev level with main

```bash
git push origin origin/main:refs/heads/dev
```

This is a fast-forward because `main` now contains all of `dev`. If git refuses it, someone merged
to `dev` during the release. Then open a PR that merges `main` into `dev`. Never force-push `dev`.
Delete the release branch afterwards (`git push origin --delete release/<version>`).

## 9. Confirm

- `gh run list --branch main --limit 3`: R-CMD-check and pkgdown on `main` pass.
- `gh release view v<version>`: the release exists and points at the tag.
- The pkgdown site (https://thecartercenter.github.io/erifunctions/) shows the new version
  once the pkgdown run finishes.
- `gh issue list --state open` no longer lists the issues the release closed. Close any that did
  not close by hand, with a comment naming the release.

## Why a merge commit, not a squash

A squash merge puts the release on `main` as one new commit that `dev` does not contain. After
that, `dev` and `main` never line up again, and every later release PR would show the whole history
again. With a merge commit, `main` contains every `dev` commit, so step 8 is a plain fast-forward.
