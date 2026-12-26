# Stage 2 independent disproof

Reviewed `20a6d77cc7837e8c60956a752b30ae5ee7ad43f8`. Two survived, four were disproved and one was vetoed.

Read all six Stage 1 files, including ci-wins.md and 10wh.md. Count the separate Fibonacci candidate once alongside S1 through S6. SBCL 2.5.2.debian and FiveAM 1.4.3 ran asdf:test-system :paip with 76 passes in 11 tests, zero skips and zero failures. Runtime enumeration matched all 13 exports in api-surface.before.txt. No API or build changes are proposed for removal.

## CI and victim sleeps

Neither workflow nor the suite contains a fixed sleep or a timeout or cancellation victim. Keep all victim delays intact. Job limits and concurrency cancellation are separate controls. The overlay, instrumented coverage, implementation tests and CLI example check distinct outputs. No verified CI saving or action change.

## S1 Unused private LOOKUP (survived)

src/paip.lisp:28-47,186-187

SBCL reports LOOKUP as internal. Case-insensitive git grep outside the audit finds only its definition. No ASDF entry, handler registration, README example or test invokes it. MATCH-VARIABLE and INSTANTIATE-PATTERN both check the association before extracting its value, as required by the NIL and missing-variable tests. LOOKUP loses that distinction, but no live bug follows. Only the unused definition qualifies. Unknown out-of-tree users of paip::lookup cannot be excluded.

## S2 Binding accessors (disproved)

src/paip.lisp:28-32,43-47,185-187

Both accessors remain live even without LOOKUP. GET-BINDING returns the pair and BINDING-VAL reads its payload. This distinction explains why (?x ?x) matches (nil nil) but fails on (nil a), and why an unbound template variable remains intact. Inlining would remove shared PAIP terminology with no demonstrated gain.

## S3 Handler dispatch (disproved)

src/paip.lisp:49-80,158-161

The second property read is real. The first read selects a branch and the second supplies FUNCALL. No callback intervenes. Segment handlers receive the entire pattern and single handlers its rest. Segment backtracking and combinator tests exercise both conventions. No failure or measured 1.5x gain supports changing this live dispatch path.

## S4 Manual rename script (vetoed)

rename.sh:3-6, test/paip.lisp:118

No in-tree caller is required for an executable maintenance script. Commit 8b2ee7e explicitly updated both traversals to skip .git. Its lowercase substitution would rename fibonacci-cli even though the ASDF system is already paip. That is a reason to avoid running it on this tree. It does not establish that external scaffolding users have retired it. Preserve the entry point.

## S5 Packaging modes (disproved)

flake.nix:55-126, recipe, apps, packages and overlays

Both definitions repeat library and test expressions. Each implementation selects one mode. SBCL and CCL build a program, while the other five load ASDF at startup. The repeated text causes no duplicate job. Test apps, library packages and overlays depend on the selected outputs. Nix was unavailable for derivation comparisons. No observed defect or quantified saving justifies extraction.

## S6 Settings labels (disproved)

flake.nix:13-32

The labels group pname and src with Lisp dependencies, native dependencies and supported implementations in one settings block. Removing two short headings is cosmetic and breaks the consistent navigation pattern.

## 10WH-1 Fast doubling for large Fibonacci indices (survived)

10wh.md, src/paip.lisp:8-17,194-205

The independent alternating-order run cleared 1.5x in every pair. Preserve the single return value, the base case of 1 through index 2 and ceiling for larger fractional inputs. The CLI prints the result and the overlay checks FIB at 10. The timing applies only to arithmetic with validation at 30000 on SBCL. It establishes no small-input, CLI, CI or other Lisp speedup.

## Independent benchmark

Use the functions in 10wh.md with the pinned system. Compare results from -3 through 100 by halves and compare multiple-value lists at 2.1, 3.9d0, 101, 999, 4096, 29999, 30000 and 30001. All matched. In one warm process alternate AB and BA starting with AB. Each row lists microseconds for 8 original calls (A) and 800 fast calls (B) in that column order. Check every result against the original. The median of 100 * A / B was 66.67x, with a minimum of 52.00x.

```
60002 100001
68002 96002
68001 96003
52001 100002
56000 84001
72002 96002
68001 88002
56001 84001
48001 84002
60002 88002
64001 100001
52001 84001
```
