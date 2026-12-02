%define debug_package %{nil}
# The payload is shell, text headers and small assembly shims; there is nothing
# to extract debuginfo from.
%define __os_install_post %{nil}

Name:           musa-cuda-compat
Version:        1.0.0
Release:        4%{?dist}
Summary:        CUDA source compatibility layer for the MUSA runtime (MTT S30)

License:        MIT
URL:            https://github.com/TheCreateGM/musa_fedora
Source0:        %{name}-%{version}.tar.gz
BuildArch:      x86_64

BuildRequires:  make
BuildRequires:  gcc
# Link verification: the shims are checked with --no-undefined against the
# exact runtime whose symbols they jump to. The project repo supplies it.
BuildRequires:  musa-runtime = 1.5.4

# The layer maps CUDA names onto MUSA 1.5.4 symbols, so it must match the
# runtime it was generated from. Install the compiler for the nvcc wrapper.
Requires:       musa-runtime = 1.5.4
Requires:       musa-sdk >= 5.2.0
Requires:       gcc
Requires:       glibc
Requires:       python3

%description
A CUDA source-compatibility layer for the Moore Threads MUSA runtime on
Fedora.

It lets unmodified CUDA source build and run on an MTT S30:

* CUDA-named headers (cuda_runtime.h, cuda.h, cuda_fp16.h, ...) that include
  the MUSA equivalents and then map the CUDA API onto MUSA names;
* an nvcc-compatible driver (bin/nvcc) that translates an nvcc command line
  into an mcc invocation for the real device (mp_10), so CMake's CUDA
  language support, Meson and plain Makefiles work;
* libcudart / libcuda jump shims whose entry points tail-call the MUSA
  1.5.4
  runtime and driver API, so pre-linked CUDA objects resolve too;
* musify-text: a CUDA<->MUSA source porting tool whose name table is derived
  from these same export-verified maps, with an honest report of anything it
  cannot map;
* CMake discovery: find_package(MUSA) (package mode and module mode) with
  musa_add_executable / musa_add_library helpers that drive mcc against the
  validated 5.2.0 compiler + 1.5.4 runtime pair for the MTT S30 (mp_10).

This is a source-compatibility layer, not an emulator: kernels are compiled by
mcc for the S30 and library calls land on real runtime symbols. Only the
subset of the CUDA API that the installed MUSA runtime actually exports is
mapped; anything else fails at compile or link time instead of silently doing
nothing. See the compatibility matrix in the project documentation.

The layer targets the MUSA 1.5.4 runtime because that is the runtime validated
with the mtgpu 3.1.0 kernel driver on this GPU. The separate MUSA 5.x runtime
issues a query the 3.1.0 driver does not implement, so it is not used here.

%prep
%autosetup -n %{name}-%{version}

%build
# Assemble the jump shims from the committed assembly sources, and build the
# empty device-runtime stub. CMake's CUDA support always links cudadevrt and
# cudart; MUSA bundles device code in mcc, so the stub only satisfies the name.
make all
printf '/* device runtime placeholder: MUSA bundles device code in mcc */\n' >cudadevrt.c
gcc -O2 -fPIC -shared -o libcudadevrt.so cudadevrt.c -Wl,-soname,libcudadevrt.so

%install
mkdir -p %{buildroot}%{_libdir}/%{name}/{bin,include,lib64,cmake,nvvm/libdevice}
install -m 0755 bin/nvcc bin/cuda-config bin/nvlink bin/fatbinary \
    %{buildroot}%{_libdir}/%{name}/bin/
install -m 0755 bin/musify-text %{buildroot}%{_libdir}/%{name}/bin/
install -m 0644 include/*.h %{buildroot}%{_libdir}/%{name}/include/
install -m 0755 libcudart.so.11.0 libcuda.so.1 \
    %{buildroot}%{_libdir}/%{name}/lib64/

# CMake discovery: package mode via the standard search dir (find_package
# (MUSA) and find_package(MUSA 1.5) resolve without any module-path edits),
# plus the same module for ports that append it to CMAKE_MODULE_PATH the
# vendor way.
mkdir -p %{buildroot}%{_libdir}/cmake/musa
install -m 0644 cmake/FindMUSA.cmake cmake/MUSAConfig.cmake \
    cmake/MUSAConfigVersion.cmake %{buildroot}%{_libdir}/cmake/musa/
install -m 0644 cmake/FindMUSA.cmake %{buildroot}%{_libdir}/%{name}/cmake/
mkdir -p %{buildroot}%{_bindir}
ln -s ../lib64/%{name}/bin/musify-text %{buildroot}%{_bindir}/musify-text

# Convenience aliases inside the compat root.
ln -s libcudart.so.11.0 %{buildroot}%{_libdir}/%{name}/lib64/libcudart.so.11
ln -s libcudart.so.11.0 %{buildroot}%{_libdir}/%{name}/lib64/libcudart.so
ln -s libcuda.so.1 %{buildroot}%{_libdir}/%{name}/lib64/libcuda.so
# Static runtime variants and the empty device-runtime stub map onto the MUSA
# archives: CMake's CUDA support always links these names.
ln -s ../../../local/musa/lib/libmusart_static.a \
    %{buildroot}%{_libdir}/%{name}/lib64/libcudart_static.a
ln -s ../../../local/musa/lib/libmusa_static.a \
    %{buildroot}%{_libdir}/%{name}/lib64/libcuda_static.a
install -m 0755 libcudadevrt.so %{buildroot}%{_libdir}/%{name}/lib64/

# Toolkit discovery: CMake requires <root>/nvvm/libdevice to exist.
ln -s ../../../../local/musa-5.2/mtgpu/bitcode/libdevice.bc \
    %{buildroot}%{_libdir}/%{name}/nvvm/libdevice/libdevice.10.bc

# Also expose the shims on the default library path so a plain `-lcudart`
# works without -L, and so already-linked CUDA binaries run.
ln -s %{name}/lib64/libcudart.so.11.0 %{buildroot}%{_libdir}/libcudart.so.11.0
ln -s %{name}/lib64/libcudart.so.11.0 %{buildroot}%{_libdir}/libcudart.so.11
ln -s %{name}/lib64/libcudart.so.11.0 %{buildroot}%{_libdir}/libcudart.so
ln -s %{name}/lib64/libcuda.so.1 %{buildroot}%{_libdir}/libcuda.so.1
ln -s %{name}/lib64/libcuda.so.1 %{buildroot}%{_libdir}/libcuda.so
ln -s %{name}/lib64/libcudadevrt.so %{buildroot}%{_libdir}/libcudadevrt.so

# Conventional CUDA_HOME, but only if nothing else owns it.
mkdir -p %{buildroot}/usr/local
ln -s ../lib64/%{name} %{buildroot}/usr/local/cuda

install -d -m 0755 %{buildroot}%{_sysconfdir}/ld.so.conf.d
echo '%{_libdir}' > %{buildroot}%{_sysconfdir}/ld.so.conf.d/musa-cuda-compat.conf

install -d %{buildroot}%{_mandir}/man1
%{__gzip} -9c %{_builddir}/%{name}-%{version}/README.md > %{buildroot}%{_mandir}/man1/musa-cuda-compat.1.gz

%post -p /sbin/ldconfig
%postun -p /sbin/ldconfig

%files
%doc README.md include/musa_cuda_compat_base.h
%{_bindir}/musify-text
%{_libdir}/cmake/musa/
%{_libdir}/%{name}/
%{_libdir}/libcudart.so.11.0
%{_libdir}/libcudart.so.11
%{_libdir}/libcudart.so
%{_libdir}/libcuda.so.1
%{_libdir}/libcuda.so
%{_libdir}/libcudadevrt.so
/usr/local/cuda
%config(noreplace) %{_sysconfdir}/ld.so.conf.d/musa-cuda-compat.conf
%{_mandir}/man1/musa-cuda-compat.1.gz

%changelog
* Wed Dec 02 2026 MUSA Fedora Team <musa@fedoraproject.org> - 1.0.0-4
- Build the libcuda/libcudart jump shims from the committed assembly and C
  sources in every target chroot.  The source-staging helper previously copied
  the maintainer's working tree wholesale, so an existing in-tree `make` could
  put host-built libcuda.so.1/libcudart.so.11.0 and Python __pycache__ files
  into the SRPM and let make treat them as up to date instead of rebuilding.
  Stage source files only and fail the helper if those artifacts ever appear
  in the archive again.

* Mon Nov 30 2026 MUSA Fedora Team <musa@fedoraproject.org> - 1.0.0-3
- Fix a hard crash in CUDA 13 clients (observed as every `ollama` runner
  dying with SIGSEGV right after "discovering available GPUs"). MUSA 1.5.4's
  muGetExportTable ignores the requested table id and returns its MUPTI
  accessor table, whose entries are pointers to accessor structs; CUDA
  expects an array of function pointers. cuGetExportTable in the shim now
  validates the returned table (every non-NULL entry must live in an
  executable mapping) and reports CUDA_ERROR_NOT_SUPPORTED with a NULL table
  when it is not CUDA-ABI shaped. CUDA 13's discovery path then skips the
  optional notifier instead of calling into libmusa's .data.
- cudaGetExportTable now clears the caller's table pointer before forwarding,
  so a client that ignores the return code sees NULL rather than a stale
  pointer (musaGetExportTable returns NOT_SUPPORTED for every id).
- Entry points with hand-written logic are excluded from the generated jump
  tables (gen-cuda-compat.py gained an override list and asserts each
  override still shadows an exported symbol and that its MUSA target exists).
- New hardware test tests/cuda-compat/export-table.c checks the contract and
  replays the CUDA 13 call pattern; the suite is 17/0/0 on the MTT S30.
* Fri Nov 27 2026 MUSA Fedora Team <musa@fedoraproject.org> - 1.0.0-2
- Add musify-text: CUDA<->MUSA source porting tool driven by the generated
  export-verified name maps; reports unmapped CUDA tokens and the entry
  points that need the runtime-ABI pin (no silent failures by design).
- Add CMake discovery: MUSAConfig.cmake package-mode files under
  %{_libdir}/cmake/musa plus FindMUSA module, so find_package(MUSA) and
  musa_add_executable/musa_add_library build MUSA-named sources against the
  validated 5.2.0 compiler + 1.5.4 runtime split (S30: mp_10).
- Ship generated musa_rt154_names.h: force-included by the CMake module to
  undo SDK header version renames (musaGetDeviceProperties -> _v2 and the
  eight mu* renames) whose targets the 1.5.4 runtime does not export.

* Thu Nov 26 2026 MUSA Fedora Team <musa@fedoraproject.org> - 1.0.0-1
- Initial package. Generated CUDA-to-MUSA header maps for the subset of the
  CUDA API the 1.5.4 runtime exports, the nvcc-compatible mcc driver, and
  ABI-identical libcudart/libcuda jump shims. Validated on MTT S30 hardware
  with the 3.1.0 driver + 1.5.4 runtime combination.
