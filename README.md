<p align="center"><img src="docs/assets/banner.png" alt="cl-paip: Common Lisp code from Peter Norvig's PAIP book, built with Nix on 7 Lisp systems" width="880"></p>
<p align="center"><strong>Common Lisp code from Peter Norvig's PAIP book, built with Nix on 7 Lisp systems</strong></p>
<p align="center"><a href="https://github.com/conao3/cl-paip/actions/workflows/test.yml"><img src="https://github.com/conao3/cl-paip/actions/workflows/test.yml/badge.svg?branch=master" alt="CI"></a> <a href="LICENSE"><img src="https://img.shields.io/github/license/conao3/cl-paip" alt="License"></a> <a href="https://github.com/conao3/cl-paip/stargazers"><img src="https://img.shields.io/github/stars/conao3/cl-paip?style=flat" alt="GitHub stars"></a></p>
<p align="center"><a href="#quick-start">Quick Start</a> | <a href="#capabilities">Capabilities</a> | <a href="#license">License</a></p>

# cl-paip

Running Common Lisp code from Peter Norvig's *Paradigms of Artificial Intelligence Programming* (PAIP) across modern Lisp systems often runs into ASDF loading issues and local environment drift. `cl-paip` packages the book's programs as an ASDF `package-inferred-system` (`paip.asd`) with FiveAM tests and Nix flakes targeting 7 Common Lisp implementations.

## Quick Start

Clone the repository and run the sample entrypoint or test suite with Nix flakes:

```sh
git clone https://github.com/conao3/cl-paip.git
cd cl-paip
nix run .#main-sbcl -- 10
```

Run the FiveAM test suite and SBCL coverage report:

```sh
nix run .#test-sbcl
nix run .#coverage-sbcl
```

Run all flake checks across configured Lisp implementations:

```sh
nix flake check
```

Start an interactive SBCL development shell with the project dependencies loaded:

```sh
nix develop -c sbcl
```

Inside SBCL, load the system and run tests directly:

```lisp
(asdf:load-system "paip")
(asdf:test-system "paip")
```

## Capabilities

- **ASDF `package-inferred-system`**: Organized under `paip.asd` so individual PAIP modules load cleanly with explicit package dependencies.
- **Multi-implementation Nix flakes**: Builds and checks across 7 Common Lisp systems including SBCL, CCL, ECL, ABCL, Clasp, and CLISP.
- **FiveAM test suite**: Automated unit tests runnable via `nix run .#test-sbcl` or `nix flake check`.
- **Coverage reporting**: Generates SBCL test coverage output via `nix run .#coverage-sbcl`.

## License

Apache License, Version 2.0. See [LICENSE](LICENSE) for details.
