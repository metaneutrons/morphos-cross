# Contributing to morphos-cross

## Development workflow

Create a focused branch from `main`. Use descriptive branch names such as `fix/linux-linkage` or
`feat/macos-universal`. Direct commits to `main` are blocked by the local hooks and by GitHub's
repository rules.

Install the local hooks and run the repository checks:

```sh
make setup
make check
```

`make check` needs `shellcheck`, `actionlint`, `gitleaks`, `lefthook` and ripgrep. Building the
toolchain is a separate, long job:

```sh
scripts/ci-build.sh          # build, package and test for this machine
scripts/docker-build.sh      # the same for Linux, inside the pinned build container
make patches-check           # one minute: do the patches still fit the pinned sources?
```

## Commits and pull requests

Commit messages and pull request titles must follow Conventional Commits. Accepted types are
`feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`, and `revert`.
Use a lowercase optional scope and keep the subject at or below 100 characters. Everything written
into the repository is English.

Pull requests explain the reason for the change, describe validation, and disclose remaining risk.
The repository uses squash merges, so the pull request title becomes the commit subject on `main`.
One pull request carries changes of one kind.

Do not commit build output, downloaded archives, or any file of the MorphOS SDK. The SDK belongs to
the MorphOS Team; the release archives deliberately do not contain it.

## Patches

Our patches to the MorphOS sources live in `patches/<SDK date>/<component>/`. They are applied after
the patches of the MorphOS Team, in name order and without fuzz, and each starts with a comment that
says why it exists. Prefer a configure option or a step after installation to a patch: a patch breaks
when the compiler source moves.

## Versions and releases

There is no release pull request. The version comes from `pins.env`: the SDK date plus a revision,
tag `v<SDK date>-r<revision>`. A merge to `main` that changes `pins.env` starts the release pipeline
when that tag does not exist yet.

- A new SDK: run `scripts/pin-sdk.sh`, which fetches both archives, computes their SHA-256 and
  rewrites the pins. Check `make patches-check`; fix a patch that no longer fits.
- A rebuild of the same SDK (a fix in the scripts or patches): raise `REVISION` in `pins.env`.

A change to scripts, patches or the build container without a change to `pins.env` produces no
release. CI builds and tests it on every pull request that changes a path the builds read. A pull
request that touches only documentation, repository tooling or the release and Dependabot workflows
skips the three builds, because `tools/plan-ci.sh` classifies the changed paths and selects the
full scope for every path it does not know. Pushes to `main` always build.

### Package channels

Every release also carries the Debian packages (`morphos-cross_<version>_amd64.deb` and `_arm64.deb`),
the Homebrew formula (`morphos-cross.rb`) and the AUR recipe (`PKGBUILD`, `morphos-cross-bin.SRCINFO`),
produced from the archives of the same run, signed and attested like the archives. The MorphOS SDK is in
none of them: the Debian maintainer scripts fetch it with `morphos-cross-sdk install --best-effort`, which
never fails the installation, the formula takes it as a resource and the PKGBUILD as a source.

Before the promotion, the formula is installed with Homebrew on all three hosts and the recipe is built and
installed in an Arch container, both from the public prerelease. If one of them fails, the release is not
promoted. After the promotion the workflow asks [release-hub](https://github.com/metaneutrons/release-hub)
to publish each channel. The hub checks the attested files, publishes them and reads them back.

| Channel | Project in release-hub | Target |
| --- | --- | --- |
| Homebrew | `morphos-cross` | pull request in `metaneutrons/homebrew-tap` |
| AUR | `morphos-cross-bin` | `morphos-cross-bin` |
| APT | `morphos-cross` | `deb.metaneutrons.cc` |

The only credential is the App that may start the hub's workflows: the variable `ARCHIVE_DISPATCH_CLIENT_ID`
and the secret `ARCHIVE_DISPATCH_PRIVATE_KEY` in the environment `release`. The run stops before anything
public changes when it is missing.

The environment `release` has no required reviewers. What stands before a release is the merge of a
`pins.env` change into `main`, which needs the required check `CI Success`, and the environment's
deployment branch policy, which hands its secrets to `main` and `v*` only. A reviewer would approve the
run of the merge they just made. The App `metaneutrons-apt-dispatch` also serves other repositories of the
maintainer; rotating its private key means replacing the secret in each of them.

`make check` runs the probes of the packaging scripts. The Debian package is built and installed in clean
containers by `scripts/test-deb.sh`, and `tools/release/aur.sh verify` builds the AUR recipe in an Arch
container.

If a release run fails before the candidate is public, it left a draft: delete it
(`gh release delete v<version> --yes`, the tag stays and is reused) and re-run the Release workflow
from `main`. Once the prerelease is public, re-run only the failed jobs of the same run, and only for a
fault outside the release, such as a runner or a download. If formula or recipe do not work, fix forward
with the next revision; no channel has the prerelease, so it can be deleted. A published release is final.
If a channel failed after the promotion, re-run that job: repeating a request changes nothing that is
already published.
