# Proposal

**Closed (OP, 2026-12-22): no Rust toolchain in Shuttlecraft.** It would add 733 MB, and rustup
already covers this machine. The text below is kept for the record.

## Why

The Neovim setup needs a compiler toolchain anyway (tree-sitter parsers, plugins that build native
code), and many of the tools used here are cargo tools. Today both need separate installs next to
Shuttlecraft.

## What Changes

Later: ship Rust (rustc, cargo) with the compilers and linker it needs (GCC, binutils, CRT,
headers, LLVM libs), from the ucrt64 packages. `extras.sh` currently drops headers and static
libs, and would have to keep the ones a compiler needs.

Sizes, installed: rust 241 MB, gcc 173 MB, binutils 44 MB, crt 130 MB, llvm-libs 145 MB, plus
headers.

## Open questions

- In every download, or an opt-in variant or switch?
- How it lives next to an existing rustup in `~/.cargo\bin`: which one wins on PATH?
- ucrt64 builds `windows-gnu`; do any Neovim plugins or tools need the MSVC target?
