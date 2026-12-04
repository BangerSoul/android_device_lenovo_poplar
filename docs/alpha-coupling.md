# Alpha coupling guard (Poplar, 20261204)

This documents the alpha-coupling guard for the fixed-partition bundle. The guard complements
the existing descriptor/vbmeta coupling in the CI workflow with an explicit
**fingerprint coupling** check between the vendor_dlkm build and the system build.

## What is being coupled

The fixed-partition bundle is assembled from:

- newly built `boot`, `init_boot`, `vendor_boot`, `vendor`, `vendor_dlkm`, `system_dlkm`,
  `vbmeta_vendor`
- unchanged logical partitions taken from an alpha release: `system`, `system_ext`, `product`,
  `odm_dlkm`, and the system-side vbmeta chain pieces (`vbmeta_system`, etc.)

Because `vendor_dlkm` and `system_dlkm` (and the vendor vs system SEPolicy, TEE/Keymaster/TEEI,
and HAL set) are built from the same source tree at the same time, they must be paired with a
matching system source image. The guard therefore couples:

- the **vendor_dlkm build identity** (from `vendor_dlkm/build.fingerprint` / vendor build props)
- the **system build identity** (from `system/build.fingerprint` / `ro.build.fingerprint` / security
  patch level)

If the vendor_dlkm and the system image do not come from the same alpha/lineage source drop,
the bundle must not be flashed as if it were a coherent release.

## Why a fingerprint check, not only AVB descriptors

The CI workflow already uses `--include_descriptors_from_image` and the alpha release download to
keep the AVB/vbmeta logical-partition descriptors consistent. That is necessary but not sufficient
for the kind of coupling this bundle needs:

- AVB descriptors cover partition integrity and chaining, not whether the vendor DLKM set, SEPolicy,
  TEEI/THH, keymaster service, and vendor `.rc`/init files match the system image’s expected vendor
  stack.
- A mismatched vendor/system pair can still pass AVB verification while behaving incorrectly at boot
  (for example, a vendor DLKM HAL or keymaster service that does not match the system-side expectation).

A fingerprint coupling check is a lighter-weight, explicit guard on top of the AVB coupling: it
refuses to treat mismatched vendor/system sources as the same release.

## How the guard is intended to be used

The companion script `alpha_coupling_check.sh` is a **comparison tool**, not a full enforcement
mechanism by itself. Intended uses:

- **Preinstall / post-download guard** in a packaging or install step: compare the two fingerprints
  before publishing or flashing the bundle.
- **Installer-side guard** where an installer can read the bundle contents and compare them.
- **Runtime early check** in an early daemon or init script that can compare the installed fingerprints
  and warn/abort if they are inconsistent.

Limitations:

- A script cannot stop an already-flashed mismatched image from booting without an early init / web
  installer hook or a boot-time enforcement point.
- The script is a guard, not a substitute for building vendor and system from the same source drop.

## The single combined release alternative

The cleanest alternative to a fingerprint guard is a **single combined release** that ships
vendor and system images built from the same source drop and signed together. If that is available,
the coupling problem largely disappears because vendor and system are released as one unit.

For this project, the practical shape right now is the fixed-partition bundle plus an external
system source. The guard exists to make that shape safer, not to replace a combined release.

## Relationship to the existing workflow

The existing `build-fixed-partitions.yml` already:

- uses `--include_descriptors_from_image` to carry over unchanged logical-partition AVB descriptors
  from the base alpha release
- downloads the unchanged partitions from the named alpha release
- rebuilds `vbmeta.img` across the new and unchanged partitions

The alpha-coupling script is meant to sit alongside that: it checks the **fingerprint identity**
matching, while the workflow checks the **AVB/partition descriptor** matching. Both matter.

## Verification status

This guard is documented and scripted, but it has **not** been executed end-to-end in a release
flow here. Treat it as a guard definition plus a comparison script, not as a proven enforcement
path. Device and release-flow testing are still required.
