# Repository Guidelines

## Project Structure

This repository contains azooKey keyboard layouts in CustardKit JSON format. The four `layouts/onishi-{ja,en}-duo-{compact,wide}.json` files are the Duo layouts. Use `japanese_flick-spacing.json` as a reference for grid spacing.

`schema/custard.schema.json` is the repository's Draft 2020-12 schema. VS Code and Zed associate it with layouts through `.vscode/settings.json` and `.zed/settings.json`. Schema tests live in `tests/test_custard_schema.rb`.

## Development and Validation

Layout JSON imports directly into azooKey. There is no build step. With mise installed, run these commands from the repository root.

```sh
mise trust
mise install ruby
mise run setup
mise run test
```

## Editing Layouts

- Use two-space indentation for JSON and keep Japanese characters readable as UTF-8. Use two-space indentation for Ruby.
- Keep each Duo layout's identifier aligned with its filename stem. When renaming one, update custom tab targets, editor associations, tests, and README references.
- Check tap, long-press, and flick actions separately. Update the corresponding labels when changing what a key inputs.
- Check coordinates and widths whenever changing a `grid_fit` layout. A gap is an area with no key assigned. Keep Japanese and English variants aligned when the change applies to both.

## Testing

Use Minitest with `test_*` methods. The suite uses `json_schemer` to validate layouts and exercise schema rules. For placement changes, also check bounds and overlaps. For behavior changes, import the affected layouts into azooKey and check the relevant actions, icons, and tab switches.

## Commits and Pull Requests

Start commit subjects with the template's emoji and an English verb. Open pull requests as drafts. Link the issue if one exists, explain why the change is needed and how it works, and report what you verified. Include screenshots when they help reviewers assess a visible layout change.
