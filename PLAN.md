# open-iov-rs on a bare-metal NixOS host

Research for running [open-iov-rs](https://github.com/luke/open-iov-rs) on an upcoming bare-metal NixOS
host. The host's config is written separately; this branch covers only what open-iov-rs needs and the
pieces the host would import. Nothing here is wired into the flake yet. When the work starts, this file
becomes `packages/vgpu-rs/README.md`.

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

## Inputs from the host config

Left open until the host config exists; nothing below assumes an answer.

- The GPU: model, PCI ID and BDF. It must be on the admitted list.
- The CPU vendor, which decides `intel_iommu=on` or `amd_iommu=on`.
- The kernel the host uses (`boot.kernelPackages`).
- Whether the firmware has Above 4G decoding and Resizable BAR on (without ReBAR the module uses a
  slower trapped BAR1), and whether Secure Boot is on (then the module has to be signed with an enrolled
  key).
- What else uses GPUs on the host; the card given to `vgpu_rs` is lost to the host.
- How the guests are defined and started, and which OS they run.

## Pieces this branch would add

| Path | Holds |
| --- | --- |
| `.tack/pins.toml` | `vgpu-rs`: the release DKMS tarball as a `--fixed` pin |
| `packages/vgpu-rs/package.nix` | The kernel module, taking `linuxPackages` as an argument so the host can build it for its own kernel; also installs `vgpu-rs-ctl` |
| `packages/vgpu-rs/README.md` | What it is, how to load it, the warnings above |
| A NixOS module, `flake.modules.nixos.vgpu-rs` | Options for the GPU and the mdevs, and the settings below; the host imports it |

Where the NixOS module's file goes, and how the host and its guests are set up, follow the host config.

### What upstream requires of the host

From the upstream production guide and `vgpu-rs-ctl.sh`; each maps to a NixOS option the module would set:

- The module built for the host's kernel (`boot.extraModulePackages`).
- The IOMMU in translation mode: `intel_iommu=on` or `amd_iommu=on`, without `iommu=pt` (`boot.kernelParams`).
- No host driver on the card: `nouveau` and `nvidia` blacklisted, the card bound to `vfio-pci` or left
  unbound.
- `vfio`, `vfio_iommu_type1` and `mdev` loaded before `vgpu_rs`.
- The `570.144` firmware from `linux-firmware` (`hardware.enableRedistributableFirmware` or `hardware.firmware`).
- Loading: PCI function reset of the card, then `modprobe vgpu_rs bdf=<BDF> hazard_ack=1 boot_gsp=1`,
  then mdevs created through `mdev_supported_types/<type>/create`.
- Unloading: mdevs removed, then `rmmod vgpu_rs`, with `WPR2_HI=0x00000000` in dmesg. After a failed
  teardown upstream says not to reload without a reboot.
- Guests attach an mdev as `vfio-pci` with `sysfsdev=/sys/bus/mdev/devices/<uuid>`, behind a
  `pcie-root-port` (CUDA's `nvidia-uvm` needs it on x86_64), and run NVIDIA `570.144` (Linux) or `572.83`
  (Windows).

Whether loading and unloading become a systemd service, and when it runs, depends on how the host starts
its guests.

### Steps

1. **Package.** The pin and `packages/vgpu-rs`. Done when `.#vgpu-rs` builds for the host's kernel.
2. **NixOS module.** The settings above, for the host to import. Done when the host evaluates with it.
3. **Manual load** on the host, with `vgpu-rs-ctl`: load, create one mdev, remove it, unload. Done when
   dmesg shows GSP-RM boot, the VRAM scrub and the clean teardown.
4. **Guest.** One guest with the matching NVIDIA driver. Done when `nvidia-smi` and a CUDA sample run in it.
5. **From source (optional).** Build `vgpu_rs_rust.o_shipped` from the repo with a pinned nightly and
   `rust-src` instead of using the prebuilt object.

### Risks

- Kernel updates: the C side uses internal VFIO/mdev and PCI APIs, so a kernel update can break the build.
- Firmware updates: the module asks for versioned file names, so a newer `linux-firmware` only breaks it if
  the `570.144` files are dropped.
- The project is alpha and changes quickly; update the pin on its own.
- A crash or a failed teardown affects the whole host.

## README changes when this lands

- Packages table: `vgpu-rs`, linking its README.
- Pins: the new pin.
- Whatever the host config adds (hosts, layout, backups) comes with the host.
