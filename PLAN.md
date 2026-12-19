# open-iov-rs on a bare-metal NixOS host

Research for running [open-iov-rs](https://github.com/luke/open-iov-rs) on a new bare-metal NixOS host
in this flake. Nothing here is wired into the flake yet. When the work starts, this file becomes
`packages/vgpu-rs/README.md` plus the README changes listed at the end.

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
  and datacenter cards are refused.
- Host firmware is pinned to `570.144` (GSP-RM). Guests must run exactly `570.144` (Linux) or `572.83`
  (Windows WDDM).
- Needs Linux `>= 6.13`, an IOMMU in translation mode (not `iommu=pt`), `vfio` and `mdev`.
- The host loses the GPU while the module owns it. Guests get render and compute, no display output.
- An unclean shutdown can leave the GPU's WPR2 region latched; then only a PCI reset or a power cycle helps.

## What was checked

Against the pinned nixpkgs (`26.11pre`, from `.tack/pins.lock.json`):

| Check | Result |
| --- | --- |
| Kernels | `linuxPackages` is 6.18.64, `linuxPackages_latest` is 7.3.5; both `>= 6.13` |
| Kernel config (both) | `VFIO=m`, `VFIO_PCI=m`, `VFIO_MDEV=m`, `IOMMUFD=m`, `INTEL_IOMMU=y`, `AMD_IOMMU=y`, `DRM_NOUVEAU=m`, no `nova_core`, `MODULE_SIG_FORCE` off |
| Firmware | `linux-firmware` 20261019 has every `570.144` file the module asks for: `nvidia/{tu102,tu116,ga102,ad102}/gsp/{gsp,bootloader,booter_load,booter_unload}-570.144.bin` and `nvidia/gb202/gsp/{gsp,bootloader,fmc}-570.144.bin` (some as WHENCE links to `ga102`) |
| Module build | The `v0.7.0-alpha.3` x86_64 DKMS tarball, built with plain Kbuild against `kernel.dev`, gives `vgpu_rs.ko` for both 6.18.64 and 7.3.5 without errors; `modinfo` shows `depends: vfio,mdev` |
| Other packages | `mdevctl` 1.4.0 is in nixpkgs; host-side `nvidia_x11` is 595.x, so the guest driver `570.144` must be built separately |

The module build was a throwaway derivation, roughly:

```nix
stdenv.mkDerivation {
  pname = "vgpu_rs";
  src = <unpacked DKMS tarball>;
  nativeBuildInputs = kernel.moduleBuildDependencies;
  makeFlags = kernelModuleMakeFlags ++ [
    "-C" "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
    "M=$(PWD)" "KCFLAGS=-I$(PWD)/include"
  ];
  buildFlags = [ "modules" ];
  installFlags = [ "INSTALL_MOD_PATH=$(out)" ];
  installTargets = [ "modules_install" ];
}
```

Not checked: anything on real hardware, and the from-source Rust build.

## Open questions

These decide parts of the plan; answers go here.

1. Which machine and which GPU? The GPU must be on the admitted list, and ideally one of the verified ones.
2. What drives the host's display: an iGPU, a second GPU, or nothing (headless)? The vGPU card can't.
3. CPU vendor (for `intel_iommu=on` or `amd_iommu=on`), and does the firmware offer Above 4G decoding and
   Resizable BAR? Without ReBAR the module falls back to a trapped BAR1, which is slower.
4. Host name, disks and boot loader (systemd-boot is the default; Secure Boot off).
5. Guests: Linux, Windows or both, and managed how? libvirt (closest to the upstream QEMU examples) or
   microvm.nix (declarative, but untested with mdevs).
6. Are the guests trusted? Upstream says not to rely on the isolation yet.

## Plan

### In repo terms

| Path | Holds |
| --- | --- |
| `.tack/pins.toml` | `vgpu-rs`: the release DKMS tarball as a `--fixed` pin, in a new `gpu` group. Later, if built from source: the repo itself plus a nightly Rust pin (fenix or rust-overlay) |
| `packages/vgpu-rs/package.nix` | The kernel module, taking `linuxPackages` as an argument so a host can override it with `config.boot.kernelPackages`; also installs `vgpu-rs-ctl` |
| `packages/vgpu-rs/README.md` | What it is, how to load it, the warnings above |
| `modules/services/vgpu-rs.nix` | `flake.modules.nixos.vgpu-rs`: options for the GPU (`bdf`, PCI ID) and the mdevs (name, profile, fixed UUID), and everything the host needs (below) |
| `modules/hosts/<name>.nix` | The bare-metal host: hardware config from `nixos-generate-config`, boot loader, `modules.nixos.base`, `modules.nixos.vgpu-rs` |
| `modules/services/libvirt.nix` (or a microvm module) | The guests, depending on question 5 |

`nix flake check` then evaluates the new host next to `wsl`; the package builds on `wsl` as
`nix build .#vgpu-rs`.

### What `vgpu-rs.nix` sets

- `boot.extraModulePackages = [ (pkgs.vgpu-rs.override { linuxPackages = config.boot.kernelPackages; }) ]`.
- `boot.kernelParams`: `intel_iommu=on` or `amd_iommu=on`, without `iommu=pt`.
- `boot.blacklistedKernelModules`: `nouveau`, `nvidia*`, `nova_core`, so nothing claims the card.
- `boot.initrd.kernelModules` / `boot.extraModprobeConfig`: bind the card to `vfio-pci` early
  (`options vfio-pci ids=10de:xxxx`), and load `vfio`, `vfio_iommu_type1`, `mdev`.
- The firmware comes from `linux-firmware`, which `hardware.enableRedistributableFirmware` adds; the
  generated hardware config turns that on.
- A `vgpu-rs` systemd service (oneshot, `RemainAfterExit`):
  - start: PCI function reset of the card, `modprobe vgpu_rs bdf=… hazard_ack=1 boot_gsp=1`, wait for
    `mdev_supported_types`, create each configured mdev with its fixed UUID;
  - stop: remove the mdevs, `rmmod vgpu_rs`, and fail loudly unless dmesg shows the clean teardown
    (`WPR2_HI=0x00000000`). Ordered before shutdown, after the VMs stop, so the GPU never stays latched.
  - No automatic restart: a failed teardown needs a reboot, not a reload.
- The module is never autoloaded at boot by `boot.kernelModules`; only the service loads it.

### Phases

Each phase ends on its branch with `nix flake check` passing and the user running the `sudo` steps.

1. **Hardware.** Firmware settings (IOMMU, Above 4G decoding, ReBAR, CSM off, Secure Boot off). Plain
   NixOS install; add the host to the flake with `modules.nixos.base` only.
   Done when the host switches to its flake config and `/sys/kernel/iommu_groups` is populated.
2. **Package.** The tack pin and `packages/vgpu-rs`. Done when `.#vgpu-rs` builds for the host's kernel.
3. **Manual load.** The host config without the service; load by hand with `vgpu-rs-ctl load`, create one
   `pci-4g` mdev, unload. Done when dmesg shows GSP-RM boot, the VRAM scrub and the clean teardown.
4. **Service.** The systemd unit and the mdev options. Done when a reboot brings the mdevs back with the
   same UUIDs and a shutdown tears down cleanly.
5. **Guest.** A Linux guest with NVIDIA `570.144` (a custom `hardware.nvidia.package`, since nixpkgs has
   moved on), attached behind a `pcie-root-port` (CUDA's `nvidia-uvm` needs it). Done when `nvidia-smi`
   and a CUDA sample run in the guest. Windows (`572.83`) after that, if wanted.
6. **From source (optional).** Build `vgpu_rs_rust.o_shipped` from the repo with a pinned nightly and
   `rust-src`, instead of trusting the prebuilt object; maybe run upstream's `cargo test`, Verus and Kani
   as flake checks.

### Risks

- Kernel updates: the C side uses internal VFIO/mdev and PCI APIs. A `nixos update` that moves the kernel
  can break the build (caught by `nix flake check` only if the host's toplevel is built, not just
  evaluated). Option: pin the host to `linuxPackages` rather than `_latest`.
- Firmware updates: the module asks for versioned file names, so a newer `linux-firmware` only breaks it if
  the `570.144` files are dropped.
- The project is alpha and changes quickly. Update the pin deliberately, on its own.
- A crash or failed teardown takes the host down with it. Keep this host free of anything else important,
  and back up guest disks.

## README changes when this lands

- Hosts table: the new host.
- Layout table: `modules/services/` if it isn't there yet.
- Packages table: `vgpu-rs`, linking its README.
- Pins: the `gpu` group.
- Backups: guest disk images (under `/var/lib/libvirt` or wherever question 5 puts them); the mdevs
  themselves hold nothing worth keeping.
