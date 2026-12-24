# Contributing to automata

## Development setup

You need the following tools installed:

- [Gleam](https://gleam.run/) 1.14+ (`.mise.toml` pins the local toolchain; CI formatting uses the latest Gleam 1.x)
- Erlang/OTP 27+ (CI tests 27 and 29)
- Node.js 22+ (for JavaScript-target checks)
- [just](https://github.com/casey/just) as a task runner
- [mise](https://mise.jdx.dev/) for toolchain management

Clone the repository and install the toolchain:

```console
git clone https://github.com/nao1215/automata.git
cd automata
mise install
just deps
```

`just` recipes source `scripts/lib/mise_bootstrap.sh`, so `mise activate`
is not required in the current shell.

## Running checks

Run the standard verification set with:

```console
just ci
```

This runs format check, lint, type check, Erlang-target build/test, and
JavaScript-target build/test. Individual commands:

| Command | Effect |
| --- | --- |
| `just format` | Reformat `src/` and `test/` |
| `just format-check` | Fail on formatting drift |
| `just lint` | Run `glinter` |
| `just typecheck` | Run `gleam check` |
| `just build-erlang` / `just build-javascript` | Per-target build |
| `just test-erlang` / `just test-javascript` | Per-target test |
| `just docs` | Build HexDocs HTML |
| `just clean` | Delete `build/` |

See [doc/testing.md](https://github.com/nao1215/automata/blob/main/doc/testing.md) for test coverage, independent oracles, and the scope of historical mutation runs.

## Verifying releases

Each GitHub Release attaches the tarball published to Hex (`automata-<version>.tar`), `checksums.txt`, a cosign signature bundle (`checksums.txt.sigstore.json`) and build provenance (`automata-<version>.intoto.jsonl`). The release workflow downloads the tarball from Hex after `gleam publish` and checks it against the checksum Hex records before signing it, so the tarball you get from Hex is the one that is signed and attested.

```sh
curl -fsSLO https://repo.hex.pm/tarballs/automata-<version>.tar
gh attestation verify automata-<version>.tar --repo nao1215/automata
```

To check the signature as well, download `checksums.txt` and `checksums.txt.sigstore.json` from the Release into the same directory. The workflow runs on the release tag, or on `main` when the assets of a published tag are attached again.

```sh
cosign verify-blob \
  --bundle checksums.txt.sigstore.json \
  --certificate-identity-regexp '^https://github\.com/nao1215/automata/\.github/workflows/release\.yml@refs/(tags/v.+|heads/main)$' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  checksums.txt
sha256sum --check checksums.txt
```

## Code style

- Run `gleam format src/ test/` before committing.
- The build uses `--warnings-as-errors`; fix all warnings.
- `glinter` runs in `warnings_as_errors` mode. Rule overrides live under
  `[tools.glinter]` in `gleam.toml`.
- Public API (`pub fn`, `pub type`) requires doc comments.
- Keep the cross-target core free of target-specific dependencies unless
  the module is explicitly target-gated.

## Pull request expectations

- All CI checks must pass (`just ci`).
- Include tests for new behavior.
- Use [Conventional Commits](https://www.conventionalcommits.org/) for
  commit messages (`feat:`, `fix:`, `docs:`, `ci:`, ...).
- Keep each PR to one logical change.

## Bug reports

When reporting a bug, include:

- Gleam version
- Erlang/OTP version
- Node.js version if the issue is JavaScript-target specific
- Minimal reproduction code
- Expected behavior and actual behavior

## AI assistants

You may use an LLM to write a contribution. Do not add a `Co-authored-by:` trailer or a "Generated with" line for an AI tool. A pull request that has one is closed, because it shows this file was not read.

## License

Contributions to this project are considered to be released under the
project's MIT license.
