# Rules for AI agents

The source of this file is `CLAUDE.md` in the AbyssusLib repository. Each
repository that depends on AbyssusLib has a copy, which the workflow
`.github/workflows/sync-rules.yml` of that repository updates automatically.
Change the rules only in AbyssusLib; do not change a copy.

## 1. Build only when the user asks

Build only when the user asks for a build explicitly, and never in any other
case. This includes local builds, compile tests and runs of a build workflow.
The build workflows start only by hand (`workflow_dispatch`); do not add a
trigger that starts a build automatically.

Exception: when a build that the user asked for fails, fix the cause and start
the build again yourself, without asking. Do this only while the user has not
added a request or interrupted the work since the failed build. If the user
added a request or interrupted, ask before the next build.

## 2. AbyssusLib is its own mod

AbyssusLib must not be included into any other mod. It is its own, independent
mod with its own DLL and its own build.

- A different mod has only a copy of `include/Abyssus/API.h` (in
  `src/Abyssus/API.h`). The header finds `AbyssusLib.dll` when the game runs;
  nothing is linked.
- Do not change that copy by hand. Its line `// From AbyssusLib x.y.z` tells
  its version; the build of the mod compares it with that version of
  AbyssusLib. The sync workflow (rule 3) replaces the copy with the file of
  the newest release tag of AbyssusLib.
- A mod uses the same CommonLibSSE-NG version (`lib/commonlibsse-ng`) and the
  same vcpkg baseline as the newest release of AbyssusLib. The sync workflow
  sets them. To change the CommonLibSSE-NG version, change it in AbyssusLib
  first and release a new version.
- Never add AbyssusLib (its source, its DLL or its repository) to the build,
  the package or the repository of a different mod: no submodule, no
  FetchContent, no package dependency.

## 3. This rules file

The `CLAUDE.md` of AbyssusLib is the source of these rules. They go to each
repository that depends on AbyssusLib automatically.

- A repository that depends on AbyssusLib has a copy of this file as
  `CLAUDE.md` and the workflow `.github/workflows/sync-rules.yml`. Each day
  that workflow runs `tools/sync-dependent.sh` of AbyssusLib, which copies
  this file, the header, the CommonLibSSE-NG version, the vcpkg baseline and
  the "My Other Mods" list (rule 4) into the repository. That workflow does
  not build.
- When you make a new repository that depends on AbyssusLib, or add the
  AbyssusLib header to a repository, add both files to it.

## 4. My Other Mods

The README of each mod that depends on AbyssusLib has the section
`## My Other Mods`. It lists AbyssusLib and all other mods that depend on
AbyssusLib, each with its name as a link to its repository.

- The source of the list is the section "Mods that use AbyssusLib" of the
  README of AbyssusLib, between the lines `<!-- abyssus-mods:start -->` and
  `<!-- abyssus-mods:end -->`. The sync workflow copies it into each mod,
  between the same two lines.
- When you make a new mod that depends on AbyssusLib, add its line to that
  list in AbyssusLib, and add the section to the README of the new mod.
- Do not change the list in a mod by hand; change it in AbyssusLib.

## 5. One folder for the files of a mod

A mod that depends on AbyssusLib keeps all its files (log, INI, data, cache)
in its own folder `Data/SKSE/Plugins/AbyssusLib/<mod>/`. Only the DLL (and its
PDB) stays in `Data/SKSE/Plugins`, because SKSE loads DLLs only from there.

- Get the folder only with `abyssus::ModFolder("<mod>")` of the header. Do not
  write the path in the code of the mod. `<mod>` is the name of the mod
  without spaces, the same as its DLL name.
- The package of a mod has only the DLL (and its PDB) in `SKSE/Plugins`.
  Do not put an INI, a data file or a different file of the mod into the
  package, and do not stage it from a `dist` folder. The mod makes these
  files itself in its folder when the game runs. With Mod Organizer 2 they
  then go to the overwrite folder, next to the log, where the player looks
  for them.
- Make each INI (settings, test scenarios, other default text) as
  AbyssusLib does it:
  1. Keep the default text as a file at the top level of the repository.
     Its line 2 is `; Config version: @VERSION@`.
  2. The CMake build puts the bytes of the file into the DLL
     (`file(READ ... HEX)`, then `generated/<name>.inc`), with
     `CMAKE_CONFIGURE_DEPENDS` on the file, and gives the version of the
     project to the code as a define.
  3. Copy `src/IniUpdate.h` and `src/IniUpdate.cpp` from AbyssusLib into the
     mod.
  4. When the mod loads its settings: if the file is not in the folder,
     write `iniupdate::WithVersion(default, version)`. If the file has a
     different version, add the new settings in place with
     `iniupdate::Update` and write it; the values of the player stay. Then
     read the file.
- Before you tell the user that a mod is complete, make sure that each file
  that the mod reads is made in its folder on the first launch.
- When a file of an older version of the mod is in a different place, copy it
  one time with `abyssus::AdoptOldFile(old, new)`.

## 6. Work in the branch Testing

Always work in the branch `Testing` of the repository: commit there, push
there and start builds from there. If the branch is not there, make it from
the default branch. Do not commit or push to `main` or to a different branch
unless the user asks for it. The user merges `Testing` into `main`.
