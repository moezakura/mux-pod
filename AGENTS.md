# Agent Notes

## Verification Commands

```bash
make analyze        # flutter analyze
make test           # flutter test --exclude-tags=live-sshd
make test-live-sshd # live-sshd tests against a throwaway Docker sshd (needs docker)
make build-apk      # flutter build apk --release --dart-define=GIT_REF=...
```

## Notes

- `make build-apk` in this checkout fails at the packaging step because `android/app/upload-keystore.jks` is not present. Compilation itself succeeds; this is a signing/keystore environment issue, not a code issue.
- `analysis_options.yaml` should not globally ignore `deprecated_member_use_from_same_package`. Deprecated alias tests use `// ignore_for_file: deprecated_member_use_from_same_package` instead.
- Connection settings are stored in `multiplexer` (backend + executablePath) form. Legacy `tmuxPath` is migrated on startup via `ConnectionMigration`.
- UI/theme work: read `docs/tern-style-ui/README.md` first. It is the normative Tern-style design contract and phase plan (Phase 0 tokens are a prerequisite for screen refactors). Do not edit screens before reading `design-tokens.md`, `components.md` and `phone-shell.md`.
