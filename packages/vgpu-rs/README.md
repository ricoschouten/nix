# vgpu-rs

[open-iov-rs](https://github.com/luke/open-iov-rs) packaged for NixOS: the `vgpu_rs` kernel module and its
control script, `vgpu-rs-ctl`. No host imports it yet.

## What open-iov-rs is

A Linux kernel module, `vgpu_rs.ko`, that takes over one NVIDIA GPU, boots NVIDIA's GSP-RM firmware on
it, and splits its VRAM into fixed slices that are handed to KVM guests as VFIO mdev devices. Guests run
the unmodified NVIDIA driver. Profiles are `pci-1g`, `pci-2g`, `pci-4g` and `pci-8g`.

| Part | What it is |
| --- | --- |
| `core/`, `hw/`, `ffi/`, `staticlib/` | Rust (`no_std`), built with nightly and `-Zbuild-std=core` into one relocatable object, `vgpu_rs_rust.o_shipped` |
| `kmod/` | The C side of the module (VFIO/mdev callbacks, DMA, locking), linked with that object by Kbuild |
| `scripts/vgpu-rs-ctl.sh` | Load, create and remove mdevs, status, unload |
| Releases | `vgpu_rs-<ver>-<arch>-dkms.tar.gz`: the C sources plus the prebuilt Rust object, so no Rust is needed to build the module |

State as of `v0.7.0-alpha.3` (commit `e04762d`, 13 December 2026):

- Experimental. The author's warning: it can crash the host or lose data, and it should not isolate guests
  you don't trust. No independent audit; only `core/` and the FFI layer are formally verified.
- Verified GPUs: RTX 2080 SUPER Max-Q (TU104), RTX 3090 (GA102), RTX 5090 (GB202), DGX Spark (GB10).
  231 other Turing, Ampere, Ada and Blackwell PCI IDs are admitted but untested. RTX 5060/5050, pre-Turing
  cards (Pascal, Volta) and datacenter cards are refused.
- Host firmware is pinned to `570.144` (GSP-RM). Guests must run exactly `570.144` (Linux) or `572.83`
  (Windows WDDM).
- Needs Linux `>= 6.13`, an IOMMU in translation mode (not `iommu=pt`), `vfio` and `mdev`.
- The host loses the GPU while the module owns it. Guests get render and compute, no display output.
- An unclean shutdown can leave the GPU's WPR2 region latched; then only a PCI reset or a power cycle helps.
- With Secure Boot on, the module has to be signed with an enrolled key.

## What is here

| Path | Holds |
| --- | --- |
| `.tack/pins.toml` | `vgpu-rs-dkms`: the release DKMS tarball as a `--fixed` pin |
| `packages/vgpu-rs/package.nix` | The kernel module, built with plain Kbuild from the tarball, and `vgpu-rs-ctl`. It takes `linuxPackages`, so a host builds it for its own kernel |
| `modules/system/vgpu-rs.nix` | `flake.modules.nixos.vgpu-rs`, the host settings below |

`nix build .#vgpu-rs` builds for the default kernel. For another kernel:

```nix
pkgs.vgpu-rs.override { linuxPackages = pkgs.linuxPackages_zen; }
```

The NixOS module does this with the host's `boot.kernelPackages`.

## What the NixOS module sets

A host imports `modules.nixos.vgpu-rs` and sets `hardware.vgpu-rs.iommu` to `"intel"` or `"amd"`.

| Upstream requirement | Setting |
| --- | --- |
| The module built for the host's kernel | `boot.extraModulePackages` |
| The IOMMU in translation mode | `intel_iommu=on` or `amd_iommu=on` in `boot.kernelParams`; an assertion rejects `iommu=pt` |
| Linux 6.13 or newer | An assertion on the kernel version |
| No host driver on the card | `nouveau`, `nova_core` and the `nvidia` modules blacklisted, so the card stays unbound |
| `vfio`, `vfio_iommu_type1` and `mdev` loaded first | `boot.kernelModules` |
| The `570.144` firmware | `hardware.enableRedistributableFirmware` |
| The control script | `vgpu-rs-ctl` in `environment.systemPackages` |

The blacklist covers every NVIDIA card in the machine, so the host cannot drive another NVIDIA card with
the `nvidia` or `nouveau` driver at the same time.

Not set: loading `vgpu_rs` at boot, creating mdevs, and anything about guests. Those depend on how the
host starts its guests.

## Checked

Against the pinned nixpkgs (`26.11pre`):

| Check | Result |
| --- | --- |
| Kernels | `linuxPackages` is 6.18.64, `linuxPackages_latest` and `linuxPackages_zen` are 7.3.5; all `>= 6.13` |
| Kernel config (6.18.64 and 7.3.5) | `VFIO=m`, `VFIO_PCI=m`, `VFIO_MDEV=m`, `IOMMUFD=m`, `INTEL_IOMMU=y`, `AMD_IOMMU=y`, `DRM_NOUVEAU=m`, no `nova_core`, `MODULE_SIG_FORCE` off |
| Firmware | `linux-firmware` 20261019 has every `570.144` file the module asks for: `nvidia/{tu102,tu116,ga102,ad102}/gsp/{gsp,bootloader,booter_load,booter_unload}-570.144.bin` and `nvidia/gb202/gsp/{gsp,bootloader,fmc}-570.144.bin` (some as WHENCE links to `ga102`) |
| Module build | `vgpu_rs.ko` builds for 6.18.64 and for zen 7.3.5; `modinfo` shows `depends: vfio,mdev` |
| NixOS module | A system with the zen kernel and `iommu = "intel"` evaluates without warnings |
| Other packages | `mdevctl` 1.4.0 is in nixpkgs; host-side `nvidia_x11` is 595.x, so the guest driver `570.144` must be built separately |

Not checked: anything on real hardware, and the from-source Rust build.

## Use

These need root on a host that imports the module and has an admitted card. `<bdf>` is the card's PCI
address, such as `0000:65:00.0` (`lspci -D`).

```sh
sudo vgpu-rs-ctl load <bdf>
sudo vgpu-rs-ctl create <bdf> 2g
vgpu-rs-ctl status <bdf>
sudo vgpu-rs-ctl remove <uuid>
sudo vgpu-rs-ctl unload <bdf>
```

`load` checks that the card is unbound or on `vfio-pci`, resets the PCI function, and runs
`modprobe vgpu_rs bdf=<bdf> hazard_ack=1 boot_gsp=1`. `create` prints the mdev's `sysfsdev=` path and
UUID. What `dmesg` should show, for an Ampere card:

| Step | Line |
| --- | --- |
| `load` | `vgpu_rs: M3.1 GA102 570.144 GSP-RM INIT_DONE PASS on <bdf>`, then `vgpu_rs: M4 VERUS FbHeap READY: usable=... MiB` |
| `remove` | `vgpu_rs[vm<n>]: physically scrubbed ... MiB VRAM slice in ... ms` |
| `unload` | `vgpu_rs: M3.1 teardown CLEAN (WPR2_HI=0x00000000 ...)` |

Turing cards print `M3.1 TU10x ...` and Blackwell cards `M1 GB202 ...` and `M3.1 GB202 teardown CLEAN`.
If `unload` reports `teardown FAILED`, reboot before loading again.

`vgpu-rs-ctl load` looks for the firmware in `/lib/firmware`, which NixOS does not have (it is in
`/run/current-system/firmware`), so on an admitted card it stops with "Missing ... GSP firmware" until the
script is patched. The `build` subcommand does not apply here.

A guest attaches an mdev as `vfio-pci` with `sysfsdev=/sys/bus/mdev/devices/<uuid>`, behind a
`pcie-root-port` (CUDA's `nvidia-uvm` needs it on x86_64), and runs NVIDIA `570.144` (Linux) or `572.83`
(Windows).

## Steps

1. **Package.** Done: `.#vgpu-rs` builds.
2. **NixOS module.** Written; no host imports it yet.
3. **Manual load** on a host, with `vgpu-rs-ctl`: load, create one mdev, remove it, unload. Done when
   dmesg shows GSP-RM boot, the VRAM scrub and the clean teardown.
4. **Guest.** One guest with the matching NVIDIA driver. Done when `nvidia-smi` and a CUDA sample run in it.
5. **From source (optional).** Build `vgpu_rs_rust.o_shipped` from the repo with a pinned nightly and
   `rust-src` instead of using the prebuilt object.

## Risks

- Kernel updates: the C side uses internal VFIO/mdev and PCI APIs, so a kernel update can break the build.
- Firmware updates: the module asks for versioned file names, so a newer `linux-firmware` only breaks it if
  the `570.144` files are dropped.
- The project is alpha and changes quickly; update the pin on its own.
- A crash or a failed teardown affects the whole host.
