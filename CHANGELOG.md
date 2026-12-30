# Changelog

All notable changes to this project will be documented in this file.

## Unreleased

- HTML pages are only written for modules with uncovered lines. A covered module's page
  from an earlier run is deleted.
- The summary and the start of `mix test --cover` are faster in large projects.

## 0.1.1

- Modules matching `ignore_modules` are no longer instrumented. They were already
  left out of the report, so totals are unchanged and `mix test --cover` starts sooner.

## 0.1.0

Initial release. A drop-in fork of Elixir's `Mix.Tasks.Test.Coverage` with
quieter HTML generation (silences `:cover` notices from Mimic-restored modules),
a summary table that hides fully-covered modules, and a public
`with_silenced_io/1,2` helper. Extracted from internal Tiny Robots use.
