# 0001. Use develop as the merge branch

Date: 2026-12-23

## Decision

`develop` is the integration branch. Feature pull requests merge into `develop`. `main` is the release branch and is updated from `develop` when a milestone is ready to keep.

## Why

The plan builds in gated milestones. `develop` can collect finished issues while `main` stays at the last release a stranger could run.

## Consequences

- Cut every feature branch from `develop`.
- Point CI at pull requests and at pushes to `develop` and `main`.
- Do not open feature pull requests into `main`.
