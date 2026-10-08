# Disk cost of a Tart base VM per project

Research for #271 (map #269, feeds decision #276). Measured 2026-10-08 on the Host machine, Tart 2.32.1, read-only: no VM created, cloned, run, pulled or deleted.

## Answer

- **Same Xcode image, own base VM: about 4 GB per project.** `dailyquest-base` holds 4.21 GB of blocks of its own; the other 84 GB are shared with the cached Cirrus image.
- **Different Xcode tag: about 86 GB per distinct tag, no sharing.** Two `macos-tahoe-xcode` tags have no non-zero disk chunk in common.
- **Shared provisioned VM vs one base per project, same Xcode: a difference of at most a few GB per project.** Both layouts share the 86 GB image; only the provisioning delta moves.
- **Tart has no image layering.** A VM is one `disk.img`; sharing exists only as APFS clones on the Host, made by `tart clone`.

## What is on disk today

| File | Logical | Allocated | Private (own blocks) |
|---|---|---|---|
| `~/.tart/cache/OCIs/…/macos-tahoe-xcode/sha256:a914…/disk.img` | 140 GB | 86.61 GB | 1.19 GB |
| `~/.tart/vms/dq-spike/disk.img` (cloned from the image, #201 spike) | 140 GB | 86.81 GB | 1.58 GB |
| `~/.tart/vms/dailyquest-base/disk.img` (cloned from the image, provisioned, warmed) | 140 GB | 88.46 GB | 4.21 GB |

- Real usage of the three: **92.4 GB** (86.61 + 1.58 + 4.21), since both VMs were cloned from the cached image and not from each other.
- `du -sh ~/.tart` says 244 GB and `tart list` says 88 + 86 + 86: both count shared blocks once per file. `tart list`'s Size is `totalFileAllocatedSize` ([`URL+Prunable.swift`](https://github.com/openai/tart/blob/2.32.1/Sources/tart/URL+Prunable.swift), [`List.swift`](https://github.com/openai/tart/blob/2.32.1/Sources/tart/Commands/List.swift)).
- "Private" is `ATTR_CMNEXT_PRIVATESIZE`: bytes "not trapped inside a clone or snapshot, and which would be freed immediately if the file were deleted" (`man 2 getattrlist`). The volume has no APFS snapshots (`tmutil listlocalsnapshots`), so the figure is clone sharing only.
- The `26.4` tag is a symlink to the `sha256:a914…` directory, so the two OCI rows of `tart list` are one file.
- Host volume: 994.7 GB container, 161.5 GB free (`diskutil apfs list`).
- Deleting `dq-spike` frees 1.58 GB, not 86.

## Does `tart clone` share blocks

Yes.

- `tart clone` copies `config.json`, `nvram.bin` and `disk.img` with `FileManager.copyItem` ([`VMDirectory.swift` `clone(to:)`](https://github.com/openai/tart/blob/2.32.1/Sources/tart/VMDirectory.swift#L119)).
- Apple: `copyItem(at:to:)` "automatically create[s] a clone for Apple File System volumes"; a clone "occupies no additional space on disk"; "Modifications to the data are written elsewhere, and both files continue to share the unmodified blocks" ([About Apple File System](https://developer.apple.com/documentation/foundation/about-apple-file-system)).
- Tart's own help: "Due to copy-on-write magic in Apple File System, a cloned VM won't actually claim all the space right away. Only changes to a cloned disk will be written and claim new space" (`tart clone --help`, [`Clone.swift`](https://github.com/openai/tart/blob/2.32.1/Sources/tart/Commands/Clone.swift)).
- The same holds for a clone of a local VM and a clone of a cached OCI image: one code path.
- The disk is also sparse: 140 GB logical, 86 GB allocated. Each clone can grow to 140 GB in the worst case.

## How much sharing survives a warm-up Test run

About 95%, measured on `dailyquest-base`.

- Provisioning (`brew upgrade --cask claude-code`, skills plugin) plus one warm-up Test run rewrote 4.21 GB and grew the disk by 1.85 GB net (88.46 against 86.61).
- Sharing is per block and only ever shrinks: a rewritten block never becomes shared again, even when the same bytes are written.
- A project's base costs what its provisioning and warm-up write. A bigger repo, more Swift packages or a Gradle warm-up write more.
- Sharing depends on the parent only in bookkeeping: if the cached image is pruned, the base keeps every block and now owns all 88 GB; total usage does not rise.

## How much sharing survives a different Xcode image

None that matters.

Layer digests of other tags, read from the ghcr.io manifests (metadata only) and compared with the cached `26.4` manifest:

| Tag | Compressed | Layers shared with `26.4` | Shared compressed bytes |
|---|---|---|---|
| `26.4.1` | 67.53 GB | 96 of 261 | 0.31 GB |
| `26.5` | 69.26 GB | 91 of 261 | 0.30 GB |
| `26.3` (120 GB disk) | 67.43 GB | 56 of 224 | 0.18 GB |
| `26.2` | 68.97 GB | 91 of 261 | 0.30 GB |
| `27` / `latest` | 62.05 GB | 118 of 261 | 0.38 GB |

- Every shared layer is the same single digest: the all-zero 512 MiB chunk (3.26 MB compressed). Zero chunks are holes and take no space on disk anyway.
- So a second Xcode tag is a full second image: its own pull (62 to 69 GB) and roughly its own 86 GB on disk, plus a few GB for the base VM cloned from it.
- Likely cause: each tag is a fresh Packer build from `macos-<version>-base:latest` ([`xcode.pkr.hcl`](https://github.com/cirruslabs/macos-image-templates/blob/master/templates/xcode.pkr.hcl)), so identical files land at different disk offsets.

## What Tart documents about layering and local storage

- **No layering of a project image on a provisioned image.** Tart's docs describe no such model; the quick start only says to clone, change and optionally push a VM ([quick start](https://tart.run/quick-start/)). A VM directory is `config.json` + `disk.img` + `nvram.bin`.
- **Where things live**: "Local images that you can run are stored in `~/.tart/vms/`. Remote images are pulled into `~/.tart/cache/OCIs/`" ([FAQ](https://tart.run/faq/#vm-location-on-disk)).
- **OCI "layers" are chunks of one disk, not filesystem diffs.** `tart push` cuts `disk.img` into fixed 512 MiB chunks at fixed offsets, each LZ4-compressed into one blob ([`DiskV2.swift`](https://github.com/openai/tart/blob/2.32.1/Sources/tart/OCI/Layerizer/DiskV2.swift), [Tart 2.0.0 post](https://tart.run/blog/2023/09/20/tart-200-and-community-updates/)).
- **No local blob store.** A pull writes each chunk straight into one `disk.img` per manifest digest and keeps `manifest.json` beside it; tags are symlinks to the digest directory ([`VMStorageOCI.swift`](https://github.com/openai/tart/blob/2.32.1/Sources/tart/VMStorageOCI.swift)). Two tags with the same digest share one directory; two different digests are two full files.
- **Cross-image reuse on pull saves download, not disk, by default.** Tart picks the cached image whose manifest shares the most layers, if over 1 GB, and copies those chunks locally instead of fetching them (`chooseLocalLayerCache`). The copy is a normal write, so the blocks are not shared.
- **Disk dedup is opt-in and hidden.** `tart clone --deduplicate` / `tart pull --deduplicate` clone the chosen cached disk and write only the 4 MiB pieces that differ. It was made opt-in in [PR #924](https://github.com/openai/tart/pull/924): slower pulls on fast networks, possible APFS slowdown from hole punching, and "typical disk space savings observed for Cirrus Labs images are around 12 GB per pulled VM". The flag is `help: .hidden` in 2.32.1.
- For the Xcode tags above the shared layers total 3 MB after de-duplication, under the 1 GB threshold, so neither reuse nor `--deduplicate` would apply.
- **Automatic pruning**: `tart pull` and `tart clone` delete least-recently-used cached OCI images when the volume is short of space ([FAQ](https://tart.run/faq/#automatic-pruning)). The loop sets `TART_NO_AUTO_PRUNE` (`.sandcastle/loop/tart.ts`), so it never happens there. Local VMs are not pruned unless `tart prune --entries vms` is run.

## What this means for #276

| Layout | Extra disk per project, same Xcode tag | Extra disk per project, new Xcode tag |
|---|---|---|
| One base VM per project, each cloned from the Cirrus image | provisioning + warm-up writes (4.2 GB for DailyQuest) | about 86 GB image + the same few GB |
| One shared provisioned VM, a warm-up VM per project cloned from it | warm-up writes only (under 4.2 GB) | not possible: a provisioned VM carries one image; a second one is needed, about 86 GB |

- With 161.5 GB free, the Host fits one more Xcode tag (about 86 GB), not two.
- Rebuilding a base (`setup-image.ts` deletes then clones) returns its private blocks and writes new ones; it does not accumulate.

## Not verified

- The split of the 4.21 GB between provisioning and the warm-up Test run. Only the total was measured.
- Whether that warm-up included the Gradle pre-warm.
- The on-disk allocated size of any tag other than `26.4`. "About 86 GB" assumes it matches `26.4`; only compressed sizes were read.
- The cost of a warm-up for the second repo. It was not run.
- `--deduplicate` behaviour in practice. Read from source and PR #924 only.
- The "fresh Packer build" explanation for zero layer overlap. The overlap is measured; the cause is inferred from the template.

## Sources

- Tart source at tag `2.32.1` (the repo now lives at `openai/tart`; `cirruslabs/tart` redirects there).
- Tart docs: <https://tart.run/faq/>, <https://tart.run/quick-start/>, <https://tart.run/blog/2023/09/20/tart-200-and-community-updates/>.
- Tart PRs: [#862](https://github.com/openai/tart/pull/862) (manifest saved on pull for reuse), [#924](https://github.com/openai/tart/pull/924) (dedup opt-in).
- Apple: [About Apple File System](https://developer.apple.com/documentation/foundation/about-apple-file-system); `man 2 getattrlist`.
- Host measurements: `tart list`, `getattrlist(2)` with `ATTR_CMNEXT_PRIVATESIZE`, `diskutil apfs list`, `~/.tart/cache/OCIs/…/manifest.json`, ghcr.io manifests of `cirruslabs/macos-tahoe-xcode`.
