## 0.2.0

- **BREAKING / Security fix:** Stop sending `Access-Control-Allow-Credentials: true` by default. Credentials are now opt-in and require an explicit `originChecker` (e.g. `originOneOf([...])`) or specific `Access-Control-Allow-Origin` header; combining `Access-Control-Allow-Credentials: true` with `originAllowAll` or `*` now throws an `ArgumentError`.
- **BREAKING:** Default `corsHeaders()` (with `originAllowAll`) now sends `Access-Control-Allow-Origin: *` instead of reflecting arbitrary `Origin` headers.
- Fix `Vary: Origin` handling so it is always set (and merged with existing `Vary` values) when reflecting origins or sending a specific `Access-Control-Allow-Origin`, rather than only on static overrides.

## 0.1.5

- Fix bug where user could not override 'Access-Control-Allow-Origin'.

## 0.1.4

- Fix bug where user provided headers were being overwritten.

## 0.1.3

- Update docs to make first example a bit simpler and show case `originChecker` functionality.

## 0.1.2

- Bug fix where it was unusable for authenticated requests.

## 0.1.1

- Update example to show override is optional.

## 0.1.0

- First version
