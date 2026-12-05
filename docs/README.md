# Documentation Index

This directory contains all design, planning, and operational documentation for Aaykra.

## Document Ownership

| Document | Owner | Review Cycle |
|----------|-------|--------------|
| `01-plan.md` | Architecture lead | Per release |
| `02-design-system.md` | Design lead | Per release |
| `03-tree.md` | Architecture lead | Per structural change |
| `04-build.md` | Build engineer | Per build change |
| `05-testing.md` | QA lead | Per release + hardware changes |
| `06-release.md` | Release manager | Per release |
| `07-maintenance.md` | Maintainers | Quarterly |
| `08-known-issues.md` | All contributors | Ongoing |

## Document Descriptions

| File | Description | Audience |
|------|-------------|----------|
| `01-plan.md` | Product plan, targets, feature matrix, gaps, licensing, hardware flags | All |
| `02-design-system.md` | Visual source of truth: tokens, components, typography, spacing, motion | Design, frontend |
| `03-tree.md` | Repository tree inventory, path invariants, stage ownership, omissions | All developers |
| `04-build.md` | GitHub setup, container build, snapshots, artifacts, release splitting | Build engineers |
| `05-testing.md` | Static, QEMU, and real-hardware matrices; target measurements | QA, contributors |
| `06-release.md` | Versioning, tags, checksums, signing, 2 GiB release-asset handling | Release managers |
| `07-maintenance.md` | Package refresh, branding/theme changes, licence audit, dependency mgmt | Maintainers |
| `08-known-issues.md` | Documented limitations, gaps, workarounds | All users, contributors |

## Root Documentation

| File | Description |
|------|-------------|
| `../README.md` | Project overview, quick start, links |
| `../CHANGELOG.md` | Release notes by version |
| `../CONTRIBUTING.md` | Build/test rules, licence policy, PR process |
| `../SECURITY.md` | Threat model, Secure Boot, reporting |
| `../THIRD-PARTY.md` | All third-party attributions and licences |
| `../LICENSE` | GPL-3.0-or-later for code/docs |

## Asset Documentation

| File | Description |
|------|-------------|
| `../assets/README.md` | Source-to-installed map, render commands, attribution |
| `../assets/LICENSE` | CC BY-SA 4.0 for artwork |

## Config Documentation

| File | Description |
|------|-------------|
| `../config/README.md` | live-build layout, package-list policy, generated-file rules |
| `../config/archives/README.md` | Deliberate no-op: no third-party APT |
| `../config/hooks/README.md` | (if exists) Hook purposes and ordering |

## Test Documentation

| File | Description |
|------|-------------|
| `../tests/README.md` | QEMU harness, test matrices, target measurements |

## Cross-Reference Index

### By Topic

| Topic | Documents |
|-------|-----------|
| Architecture | `01-plan.md`, `03-tree.md` |
| Visual design | `02-design-system.md`, `assets/README.md` |
| Build process | `04-build.md`, `config/README.md` |
| Testing | `05-testing.md`, `tests/README.md` |
| Release | `06-release.md`, `CHANGELOG.md` |
| Maintenance | `07-maintenance.md`, `THIRD-PARTY.md` |
| Known issues | `08-known-issues.md` |
| Security | `SECURITY.md` |
| Licensing | `LICENSE`, `THIRD-PARTY.md`, `assets/LICENSE` |
| Contributing | `CONTRIBUTING.md` |

### By Stage

| Stage | Primary Documents |
|-------|------------------|
| 1 Planning | `01-plan.md`, `02-design-system.md`, `03-tree.md` |
| 2 Live-build config | `03-tree.md` (stage 2 section), `config/README.md` |
| 3 Desktop config | `02-design-system.md`, `03-tree.md` (stage 3), `assets/README.md` |
| 4 Application layer | `03-tree.md` (stage 4), `CONTRIBUTING.md` |
| 5 Installer | `03-tree.md` (stage 5), `06-release.md` |
| 6 Boot/lock | `03-tree.md` (stage 6), `SECURITY.md` |
| 7 Services/optimization | `03-tree.md` (stage 7), `07-maintenance.md` |
| 8 Release/docs | `06-release.md`, `07-maintenance.md`, `08-known-issues.md`, all root docs |

## Contributing to Documentation

1. Edit the appropriate `.md` file
2. Follow Markdown conventions (tables, code blocks, relative links)
3. Update `CHANGELOG.md` if user-facing
4. Update this index if adding new documents
5. Run `./test.sh --static` (validates JSON/YAML/XML in docs)
6. Submit PR

## Documentation Standards

- **Format**: Markdown (GitHub-flavored)
- **Encoding**: UTF-8
- **Line endings**: LF
- **Indentation**: 2 spaces for nested lists, 4 spaces for code blocks
- **Links**: Relative within repo, absolute for external
- **Code blocks**: Fenced with language hint
- **Tables**: GitHub-flavored markdown tables
- **Headers**: ATX style (`#`, `##`, `###`)
- **Version references**: Use `v1.0.0` format for tags, `1.0` for versions