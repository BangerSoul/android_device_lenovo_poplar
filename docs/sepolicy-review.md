# Sepolicy review notes (Poplar, 20261204)

This documents the over-broad review of the three sepolicy additions made alongside the
Wi-Fi fix and recovery-decryption work. It does **not** claim recovery is fixed on device;
that requires a device test confirming `/dev/block/mapper/userdata` appears and `/data` decrypts
in recovery.

## Additions under review

1. `system/sepolicy/vendor/hal_audio_default.te`
   - `allow hal_audio_default sysfs_batteryinfo:file r_file_perms;`
   - `allow hal_audio_default persist_data_file:dir search;`
   - `allow hal_audio_default persist_data_file:file r_file_perms;`
2. `system/sepolicy/private/recovery.te`
   - `allow recovery vold_metadata_file:dir { search getattr };`
   - `allow recovery vold_metadata_file:file r_file_perms;`
3. `system/sepolicy/vendor/hal_keymaster_default.te`
   - `hal_client_domain(recovery, hal_keymaster);`

## Review verdict

- `hal_audio_default` — likely correct at the policy level if these types correspond to the exact
  AVC objects from the denials. The over-broad risk is if the allow is treated as a blanket type
  grant rather than a scoped access to the specific sysfs node and the specific persist data file.
  Re-check against the original `avc: denied` strings before declaring audio fully fixed.
- `recovery` + `vold_metadata_file` — this is the key rule for metadata-encrypted decryption, and
  it is also the one most worth scoping. The risk is granting recovery access to the whole
  `vold_metadata_file` type rather than only the metadata key directory and the operations actually
  needed (`search`, `getattr`, `read`, `open`). Preferred scope:
  - limit to the metadata key directory `/metadata/vold/metadata_encryption` and its key objects
  - limit to the minimal file perms needed to read the key blob
- `hal_client_domain(recovery, hal_keymaster)` — the correct coupling if recovery needs to call
  keymaster to unseal the dm-default-key metadata key. The risk is granting recovery any keymaster
  permission it does not use. Review the minimal set of keymaster ops before treating the client
  domain as safe by default.

## Decision

- Do not treat recovery as fixed yet.
- Recovery is **fixed at policy level, unverified on device**.
- The sepolicy changes are acceptable as a starting point only if the scoping concerns above are
  addressed. If any allow is too broad, tighten it before claiming recovery decryption is fixed.

## Device verification still needed

- Boot recovery on the device.
- Confirm `/dev/block/mapper/userdata` appears.
- Confirm `/data` decrypts (e.g. `ls /data` succeeds without `ext4 fs error`/permission failure).
- Collect `dmesg` for any keymaster/TEE/metadata-related denial or failure.

Until that happens, these rules are policy-level changes only.
