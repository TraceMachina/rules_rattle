# rules_rattle

> [!CAUTION]
> These Bazel rules are at least as unstable as Rattle itself and probably less stable.

Bazel 9 rules for [Rattle](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle).
This module exposes Anthropic's crate, proof, test and FFI rules through
[defs.bzl](defs.bzl) and adds three rules for interface builds, MIR collection
and executable output tests. All use the same upstream crate provider.

## Set up

Use Bazelisk as `bazel`. From this checkout, put the complete upstream tree
beside it. The AnTT and x86 model directories are needed during analysis.

```sh
git clone https://github.com/anthropics/rattle.git ../rattle
git -C ../rattle checkout --detach 3237c1496bb7566637d2bacf51c67d8c984d4e56
bazel build --nobuild //...
```

## Run the compiler and tests

Rattle targets x86-64 Linux with AVX2. Follow the
[bootstrap instructions](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/README.md#building-from-source)
in `../rattle/rattle` to produce `build/rattle`. Upstream estimates four to six
hours with 12 cores and 32 GiB of RAM. Then run here:

```sh
bazel build //examples/app:check //examples/app:mir
bazel run //examples/app
bazel test --test_output=errors //examples/...
```

The app prints `42`. Its library has a unit test. Both select `proved = False`
for fast iteration. The separate [proved example](examples/proved) uses the
default proof pipeline. Rattle is a research preview. Use trusted inputs and
caches only. Unproved builds have no safety guarantees.

## Use from another module

With all three checkouts in the same parent directory, add these lines to
the consuming project's `MODULE.bazel`. Bazel only applies overrides from
the root module.

```starlark
bazel_dep(name = "rules_rattle")
local_path_override(module_name = "rules_rattle", path = "../rules_rattle")

bazel_dep(name = "rattle")
local_path_override(module_name = "rattle", path = "../rattle/rattle")
```

Put `fn main() {}` in `src/main.rt` and add a sibling of `src/` named
`BUILD.bazel`:

```starlark
load("@rules_rattle//:defs.bzl", "rattle_binary", "rattle_check", "rattle_run_test")

rattle_binary(
    name = "hello",
    deps = ["@rattle//library/std"],
)

rattle_check(
    name = "check",
    crates = [":hello"],
)

rattle_run_test(
    name = "hello_test",
    binary = ":hello",
    stdout = "",
)
```

Use one crate per package with a unique name in each program. Library roots
default to `src/lib.rt`, binaries to `src/main.rt`. Both accept `.rs` for
Rattle's Rust dialect. The crate macros include `core` automatically and
discover source, specification, lemma and proof files.

| Entry point | Result |
| --- | --- |
| `rattle_library`, `rattle_binary` | Upstream crate builds with proofs enabled by default |
| `rattle_test` | Runs the named crate's `#[test]` functions through upstream harnesses |
| `rattle_exports`, `rattle_join` | Upstream foreign code integration |
| `rattle_check(crates = [...])` | Signatures and layouts (.rti and .rtc), without linking or proving |
| `rattle_mir(crate = "...")` | MIR files for a crate and its transitive dependencies |
| `rattle_run_test(binary = "...", stdout = "...")` | Requires exit zero and exact stdout including trailing newlines. Supports Bazel test args |
| `RattleInfo` | Upstream CrateInfo provider for custom rules |

## Portable checks

Run `tests/check.sh` with Bazel and Rust 2024 support on macOS or Linux.
Set `BAZEL` to override the Bazel executable. CI runs this suite.

The script analyzes the real upstream graph and checks for contract, theorem
and verdict actions. A test-only shell driver then validates compiler inputs
and writes placeholder artifacts under a separate configuration. It exercises
the link and launch path, including a deliberately mismatched stdout test.
Finally, rustc independently compiles the Rust-dialect sources and runs the
unit test and app. These checks do not invoke Rattle or establish any proofs.
