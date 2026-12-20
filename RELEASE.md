# Releasing

A version tag builds the zip and uploads it to CurseForge (project 1882064) and to a GitHub
release. The workflow is `.github/workflows/release.yml`.

Every TOC says `## Version: @project-version@`: the packager writes the tag's version into them
while it builds the zip, so the TOCs never change for a release. A copy straight from the
repository (the junctioned development copy) shows as version "dev".

1. **Changelog:** add a section for the version at the top of `CHANGELOG.md`. It becomes the
   release notes on CurseForge and GitHub.
2. **If you added a module:** `luajit tools/gen_pkgmeta.lua .` and `luajit tools/gen_modules_md.lua .`
3. **Tests:** `sh tools/run_tests.sh` must pass; the workflow runs it again.
4. **Commit and tag:**
   ```sh
   git commit -am "Release 1.14.0"
   git tag v1.14.0
   git push && git push --tags
   ```

`v1.14.0` uploads as Release, `v1.14.0-beta1` as Beta, a tag with `alpha` as Alpha. Options
and modules still say which version added them (`added = "1.14.0"`): use the version you're
about to tag.

**Needs the repository secret `CF_API_KEY`**: a CurseForge API token from
https://authors.curseforge.com/account/api-tokens, added under the repository's
Settings → Secrets and variables → Actions. Without it the GitHub release is still made, but
nothing goes to CurseForge.
