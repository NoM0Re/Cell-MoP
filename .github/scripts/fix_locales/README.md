# Locale cleanup

After copying upstream locale files into `Cell/Locales`, preview the changes:

```sh
lua .github/scripts/fix_locales/fix_locales.lua --dry-run
```

The script first applies three targeted, repeatable placeholder corrections:

- The debuff-blacklist message's icon uses `%s` in both the English key and
  its translation: 5.4.8 returns a texture file path. Its spell-ID `%d` stays.
- The known ruRU `first %d` translation regains its missing count.
- The known ptBR layout-rename translation regains its missing new name.

The latter two corrections match the exact old translation, preserving future
upstream wording changes. Other `%d` placeholders are never replaced globally.

The cleaner preserves the German spec spelling fix and Korean quote fix.
It restores missing minimap, pull, reload and MoP labels only when used.
Existing translations take precedence. The version message takes the version
and repository URL as two string arguments supplied by Cell/Comm/Comm.lua.
Do not hardcode a repository URL in a translation.

The script then scans Cell's loaded Lua sources and removes assignments from
translated files in `Cell/Locales` whose key no longer occurs as a string
literal anywhere in that code. It also retains spell type suffixes, aura
list names and labels encoded in indicator settings. Review other dynamic `L[value]` lookups and the `CORRECTED`,
`RESTORED`, `REMOVED`, and dynamic
lookup warnings, then run without `--dry-run` to apply the changes:

```sh
lua .github/scripts/fix_locales/fix_locales.lua
```

Useful modes:

```sh
# Preview without writing files
lua .github/scripts/fix_locales/fix_locales.lua --dry-run

# CI-style check; exits with 1 when locale updates are needed
lua .github/scripts/fix_locales/fix_locales.lua --check

# Parser and formatting regression tests
lua .github/scripts/fix_locales/tests/test-locale-cleaner.lua
```

Dynamic `L[...]` lookups are reported for review. Bundled libraries, tools,
code snippets, and source files excluded from the release are not scanned.
Retained locale content keeps its original formatting and encoding.
