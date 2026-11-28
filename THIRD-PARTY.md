# Third-party software in Shuttlecraft

A Shuttlecraft release bundles software by others under their own licenses. Shuttlecraft's
own MIT license (LICENSE) only covers the build scripts.

| part | license | source |
|---|---|---|
| Git (with the mimalloc patch applied) | GPL-2.0 | https://github.com/git-for-windows/git at the commit in the release notes, plus `patches/mimalloc.<tag>.patch` from https://github.com/nvimos/shuttlecraft |
| mimalloc (inside git.exe) | MIT | https://github.com/microsoft/mimalloc (vendored in `compat/mimalloc` by the patch) |
| MSYS2 runtime (msys-2.0.dll, Cygwin-based) | LGPL-3.0 with exceptions, parts GPL | https://github.com/git-for-windows/msys2-runtime |
| Git for Windows packaging (git-bash.exe, wrappers, PortableGit layout) | GPL-2.0 | https://github.com/git-for-windows/build-extra |
| MSYS2 and Git for Windows packages (bash, coreutils, perl, vim, ...) | per package, mostly GPL, LGPL, MIT, BSD | MSYS2: https://repo.msys2.org/sources/ and https://github.com/msys2/MSYS2-packages, https://github.com/msys2/MINGW-packages; Git for Windows: https://github.com/git-for-windows/MSYS2-packages, https://github.com/git-for-windows/MINGW-packages |
| Tools built with go and cargo (glow, xh, ...) | per tool, mostly MIT, Apache-2.0, BSD, MPL-2.0 | the module or crate named in `etc/go-cargo-versions.txt` |

- The exact package versions in a release are listed in `etc/package-versions.txt` and
  `etc/go-cargo-versions.txt` inside it; the package license texts are in `usr/share/licenses`
  and `ucrt64/share/licenses`.
- For the GPL and LGPL parts, the corresponding source is the upstream source of those exact
  versions at the links above, plus `patches/mimalloc.<tag>.patch` for git. On request, the maintainer will
  provide it directly.
- "Git" is a trademark of the Software Freedom Conservancy. Shuttlecraft is not Git for
  Windows and is not endorsed by the Git or Git for Windows projects.
