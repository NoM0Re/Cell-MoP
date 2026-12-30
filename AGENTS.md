# Agent Guide: Cell MoP

## Scope

This repository is NoM0Re's authorized backport of enderneko's Cell addon for
the original World of Warcraft Mists of Pandaria 5.4.8 client, build 18414
(`Interface: 50400`, Lua 5.1). MoP Classic uses a different API.

Preserve upstream Cell behavior on MoP. Keep changes small, easy to compare
with upstream, and limited to compatibility work unless the maintainer
explicitly requests a new feature.

## Permission And Attribution

`PERMISSION.md` is authoritative. Always preserve these conditions:

- The addon and top-level addon folder remain `Cell`.
- Credit to original author enderneko remains intact.
- Existing backport attribution to NoM0Re remains intact.
- The backport is not distributed for official Blizzard retail servers.
- Do not imply that the authorization grants rights to anyone besides NoM0Re.
- Copyright in the original Cell code remains with enderneko.
- NoM0Re's copyright notice covers only original backport modifications and
  additions authored by NoM0Re; it does not claim ownership of upstream Cell.

The permission grant in `PERMISSION.md` is the legal record. Do not rewrite its
substantive terms, broaden it into a public license, or describe it as a transfer
of copyright. Do not edit `LICENSE`, `PERMISSION.md`, author metadata, or
distribution wording without an explicit request consistent with that grant.

## Sources Of Truth

Use these references in order of relevance.

1. Upstream Cell r279-beta for design, saved data, names, and behavior. Start
   with `Cell_Mists.toc` and follow its XML includes in order. Compare the
   corresponding Wrath implementation before replacing a backport fix.
2. The original 5.4.8 client and its FrameXML for APIs, events, and secure UI
   behavior. Use the resolved `5.4.8` source from Gethe/wow-ui-source when
   extracted files contain patch deltas.
3. WeakAuras-MoP API documentation and working addon code for examples of
   original-client calls. Check spell and encounter IDs against build 18414.
4. Existing implementations in `Cell/Compatibility.lua` and the Mists files.

`.agents-cache/` is local, ignored reference storage only. It may contain API
sources, downloaded archives, or temporary comparison repositories, but none of
it is part of the project or release. Do not copy broad compatibility layers or
replace a working local implementation without understanding the behavioral
difference.

## Runtime And Load Order

- `Cell/Cell.toc` is the runtime entry point.
- XML loaders are sequential dependencies, not module manifests.
- Check the TOC and relevant XML loader before adding, moving, or removing a file.
- Prefer the existing Mists files, including `Cell/Core_Mists.lua`,
  `Cell/RaidFrames/UnitButton_Mists.lua`, and `Cell/Defaults/*_Mists.lua`.
- Load compatibility helpers and pools before the libraries that use them.
- Load expansion metadata before the raid-debuff module.
- Files excluded by `.pkgmeta` are development sources and must not become
  runtime dependencies.

## Porting Rules

- Preserve upstream structure, control flow, names, option keys, and saved-data
  layout wherever MoP permits it. Keep profile imports and exports compatible.
- Use Lua 5.1 syntax and original 5.4.8 event payloads.
- Keep new compatibility helpers scoped to Cell. Preserve the existing public
  pool, timer, and font globals.
- Use native APIs directly when equivalent. Use the narrowest existing `F.*`
  helper when behavior needs adaptation.
- Omit `BackdropTemplate` from frame creation. Check secure snippets, state
  drivers, click-casting, and combat lockdown against the original FrameXML.
- Use native group counts, `GROUP_ROSTER_UPDATE`, and `UnitGroupRolesAssigned`.
  Resolve specialization indices through `GetSpecializationInfo` and handle
  characters without a specialization.
- Register unit-specific events with `RegisterUnitEvent` where supported.
  Keep shared events and owner changes working across vehicle transitions.
- Preserve batched, indexed aura scans. `UnitAura` returns the spell ID at
  position 11 and the first value at 15. Combat log events pass arguments
  directly. Use native encounter events without duplicate DBM dispatch.
- Keep incoming heals, damage absorbs, and healing absorbs independent.
  Use `UnitHasIncomingResurrection` for pending resurrections.
- Keep Target Counter and Targeted Spells functional without nameplate unit
  tokens. Count known enemies by GUID on the original client.

Existing compatibility helpers cover the following areas.

- Class tokens and IDs through `F.UnitClassBase`
- Pixel alignment through `F.PixelUtil`
- Unit bars through `F.FixStatusBar` and `F.SetUnitBarTexture`
- Frame levels within 0..127 and texture sublevels within -8..7
- Atlas-to-texture mapping through `F.GetTextureInfo` and `F.SetTexture`
- Reusable indicators, mask-free progress bars, and flipbook cooldowns

## Editing

- Match surrounding style and avoid broad formatting churn.
- Preserve existing upstream semicolons and avoid adding new ones.
- Add comments only for non-obvious compatibility behavior.
- Do not edit bundled libraries, generated media, locale data, or raid-debuff
  datasets unless the task specifically requires it.
- User-facing text must use the existing localization pattern.
- Never discard unrelated work from a dirty worktree.

## Repository Maintenance

- `.pkgmeta` defines the user-facing release archive.
- `.agents-cache/` is never committed or packaged. Use it only for disposable
  downloaded references and agent metadata.
- Development tools and snippets remain outside the release package.
- Locale cleanup lives in `.github/scripts/fix_locales`. Run it in `--dry-run`
  mode before applying removals and review every dynamic-key warning.
- Do not add a second porting-notes document. Stable compatibility knowledge
  belongs here or next to the implementation that requires it.

## Diagnostics And Tooling

Luacheck/LuaRocks and the GitHub Actions lint workflow are the validation
priority.

- `.luacheckrc` is used by Luacheck and GitHub Actions.
- Do not install Lua or LuaRocks into this repository. They belong in their
  normal user or system locations.
- If `lua` or `luarocks` is missing from `PATH`, ask before making persistent
  user or system `PATH` changes. Session-local `PATH` changes are acceptable.
- If LuaRocks installed `luacheck` but it is not available on `PATH`, expose
  the maintainer's LuaRocks user binary directory for the current PowerShell
  session.

```powershell
$env:PATH = "$env:APPDATA\luarocks\bin;$env:PATH"
```

Then verify the tools and run the repository check.

```powershell
cmd /c "where lua && where luarocks && where luacheck"
cmd /c "luacheck . -q"
```

If `luacheck` is missing but `lua` and `luarocks` are available, install it in
the normal LuaRocks user location with `luarocks install luacheck`. If the local
toolchain differs from the workflow environment and matching it is not
practical, report that and treat the GitHub Actions result as authoritative.

## Validation

Run the checks relevant to the change.

- Parse every modified Lua file with a Lua 5.1 compiler when available.
- Run `luacheck . -q` after exposing the LuaRocks binary directory on `PATH`.
- Treat the GitHub Actions lint workflow as authoritative when local tooling
  differs from its Lua 5.1 environment.
- Parse modified XML and verify every TOC/XML reference exists.
- Run `.github/scripts/fix_locales/tests/test-locale-cleaner.lua` after changing
  locale tooling.
- Compare behavioral changes with the matching upstream Cell file.
- State clearly which behavior still requires testing inside the original 5.4.8 client.

Exercise login, specialization and group changes, profile round trips, aura
updates, healing absorbs, and raid-debuff lookup. Test secure clicks, vehicle
transitions, rendering, and combat lockdown in the original client.
