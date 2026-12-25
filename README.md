<p align="center"><img src="docs/assets/banner.png" alt="cl-paip: Common Lisp code from Peter Norvig's PAIP book, built with Nix on 7 Lisp systems" width="880"></p>

<p align="center"><strong>Common Lisp code from Peter Norvig's PAIP book, built with Nix on 7 Lisp systems</strong></p>

<p align="center"><a href="https://github.com/conao3/cl-paip/actions/workflows/test.yml"><img src="https://github.com/conao3/cl-paip/actions/workflows/test.yml/badge.svg?branch=master" alt="CI"></a> <a href="https://github.com/conao3/cl-paip/stargazers"><img src="https://img.shields.io/github/stars/conao3/cl-paip?style=flat" alt="GitHub stars"></a></p>

<p align="center"><a href="#features">Features</a> | <a href="#quick-start">Quick Start</a> | <a href="#supported-implementations">Supported Implementations</a> | <a href="#license">License</a></p>

<h1>cl-paip</h1>

A Common Lisp implementation of code and concepts from Peter Norvig's "Paradigms of Artificial Intelligence Programming" (PAIP). This project uses Nix for reproducible builds across multiple Common Lisp implementations.

## Features

- Pattern matching (`pat-match`) and template substitution (`instantiate-pattern`) inspired by PAIP
- Nix-based build system with support for 7 Common Lisp implementations
- FiveAM test suite with code coverage support

## Quick Start

Run the Fibonacci example or show its usage:

```sh
nix run .#main-sbcl -- 10
# args: 10
# fib(10) = 55
nix run .#main-sbcl -- --help
```

The example keeps the original base case: indices less than or equal to 2 return 1.

Run tests:

```sh
nix run .#test-sbcl
```

Write an SBCL coverage report to `coverage/` from the repository root:

```sh
nix run .#coverage-sbcl
```

Check the flake and its overlay:

```sh
nix flake check
```

Start an interactive REPL:

```sh
nix develop -c sbcl
```

Then load the project:

```lisp
(require :uiop)
(load (uiop:getenv "ASDF"))
(require :paip)
```

## Pattern Matching

Use symbols beginning with `?` as variables. `pat-match` returns an association
list of bindings, the special `no-bindings` value on success without bindings,
or `nil` on failure. Repeated occurrences of a variable must match equal values.

```lisp
(let ((bindings (paip:pat-match '(?person needs (paip:?* ?items))
                                '(alice needs a red book))))
  (when bindings
    (paip:instantiate-pattern '(request ?person ?items) bindings)))
;; => (REQUEST ALICE (A RED BOOK))
```

In list patterns, `(paip:?* ?var)` matches zero or more elements and
`(paip:?+ ?var)` matches one or more elements. Both take the shortest matching
prefix of a proper list. `(paip:?? ?var)` tries one element first and leaves the
variable unbound if it instead matches zero. For single values, use
`(paip:?is ?var predicate)`, `paip:?or`, `paip:?and`, and `paip:?not`.
Use `(paip:?if form)` as a list element for a guard; it evaluates Lisp code
with the bindings found so far. Only use guards and predicates you trust.

`instantiate-pattern` substitutes variables in nested and dotted templates.
An unbound variable stays in the template, a variable bound to `nil` becomes
`nil`, and substituted values are not processed again.

## Supported Implementations

| Implementation | Run | Test | Coverage |
|----------------|-----|------|----------|
| SBCL | `.#main-sbcl` | `.#test-sbcl` | `.#coverage-sbcl` |
| ECL | `.#main-ecl` | `.#test-ecl` | - |
| ABCL | `.#main-abcl` | `.#test-abcl` | - |
| CCL | `.#main-ccl` | `.#test-ccl` | - |
| CLISP | `.#main-clisp` | `.#test-clisp` | - |
| CMUCL | `.#main-cmucl_binary` | `.#test-cmucl_binary` | - |
| Clasp | `.#main-clasp-common-lisp` | `.#test-clasp-common-lisp` | - |

## Using as a Dependency

This project exports Nix packages and overlays for use in other projects.

### Packages

- `packages.lib-<impl>` - Library package for the specified implementation
- `packages.main-<impl>` - Executable package for the specified implementation

### Overlay

Add this project's overlay to your Nix configuration:

```nix
let
  pkgs = import nixpkgs {
    inherit system;
    overlays = [
      paip.overlays.default
    ];
  };
in
  # Use pkgs.paip-sbcl or
  # pkgs.sbcl.withPackages (ps: [ ps.paip ])
```

The overlay provides:

- `pkgs.paip-<impl>` - Executables (e.g., `pkgs.paip-sbcl`)
- `pkgs.<impl>.pkgs.paip` - Libraries (e.g., `pkgs.sbcl.pkgs.paip`), also available through `pkgs.<impl>.withPackages`

## Project Structure

This project uses ASDF's package-inferred-system. Source code is in `src/` and tests are in `test/`.

## License

Inspired by [Comamoca/nix-template](https://github.com/Comamoca/scaffold/tree/main/cl-nix) (CC0 1.0).

This project is licensed under the [Apache License 2.0](LICENSE).
