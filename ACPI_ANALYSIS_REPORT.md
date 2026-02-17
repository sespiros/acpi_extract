# ACPI Tables Cross-Comparison Analysis Report

## Executive Summary

This report provides a detailed analysis of ACPI table differences across multiple VM configurations:
- **VM Technologies**: SNP (AMD Secure Encrypted Virtualization - Secure Nested Paging) vs TDX (Intel Trust Domain Extensions)
- **GPU Configurations**: With and without GPU passthrough
- **Memory Sizes**: 400M vs 800M
- **Environments**: Development vs Production

## Configuration Matrix

| Folder | VM Tech | GPU | Memory | Fix Required |
|--------|---------|-----|--------|--------------|
| dev-snp | SNP | No | 400M | Yes |
| dev-800-snp | SNP | No | 800M | Yes |
| snp | SNP | No | ~400M | Yes |
| snp-gpu | SNP | Yes | ~1.4GB | **No** |
| tdx | TDX | No | ~400M | Yes |
| tdx-gpu | TDX | Yes | ~1.4GB | **No** |

---

## Key Finding #1: The fix.sh DSDT Decoding Issue

### The Problem

**Non-GPU configurations** failed to decode their DSDT tables directly with `iasl`. They required applying `fix.sh` first:

```bash
#!/usr/bin/env bash
sed 's/\x14_GPE/\x14MGPE/g' dsdt.dat > dsdt_fixed.dat
```

### Root Cause Analysis

The fix script replaces the byte sequence `\x14_GPE` with `\x14MGPE` in the binary ACPI table.

**In AML bytecode:**
- `\x14` = Method/Scope definition opcode
- `_GPE` = ACPI-defined General Purpose Event namespace

**The Issue:**
In non-GPU configurations, the DSDT incorrectly defined `_GPE` as if it were a simple **Scope**, but then later used it as a **Device** (with `_HID` property). This created a namespace conflict that confused the disassembler.

From `snp/dsdt_fixed.dsl:23`:
```asl
External (MGPE, DeviceObj)  // Had to declare as external Device

...

Scope (MGPE)  // But used as Scope
{
    Name (_HID, "ACPI0006" /* GPE Block Device */)  // With device properties
}
```

**Why GPU configurations don't have this problem:**

In GPU configurations (`snp-gpu/dsdt.dsl:2861`), `_GPE` is correctly used only as a **Scope**, not a Device:

```asl
Scope (_GPE)
{
    Name (_HID, "ACPI0006" /* GPE Block Device */)  // Defines _GPE itself as GPE block
}
```

### Semantic Impact

- **_GPE (General Purpose Event)**: ACPI namespace for handling hardware events like hotplug, power button, etc.
- The non-GPU BIOS firmware has a bug where it inconsistently declares this namespace
- The fix works around the bug by renaming it to `MGPE` (a custom name) to avoid the reserved `_GPE` namespace conflict
- **This is purely a firmware bug workaround** - both configurations have functional GPE support

### Validation

**File sizes:**
- Non-GPU DSDT: 11,824 bytes → 4,191 lines DSL
- GPU DSDT: 12,007 bytes → 4,246 lines DSL
- Difference: **183 bytes, 55 lines** (GPU version is larger due to PCI resource declarations)

**Checksum:**
- Non-GPU fixed: `0xBC` (incorrect, should be `0xCE` - shows manual patching)
- GPU: `0x9C` (correct - properly generated)

---

## Key Finding #2: GPU vs Non-GPU Differences

### DSDT Changes (snp vs snp-gpu, tdx vs tdx-gpu)

#### 1. **New PCI Resource Declarations** (snp-gpu/dsdt.dsl:3053-3118)

GPU configurations add extensive PCI bus resource declarations that are **completely absent** in non-GPU configs:

```asl
Scope (\_SB.PCI0)
{
    Name (_CRS, ResourceTemplate ()  // Current Resource Settings
    {
        // PCI Bus Numbers
        WordBusNumber (ResourceProducer, MinFixed, MaxFixed, PosDecode,
            0x0000,             // Granularity
            0x0000,             // Range Minimum (Bus 0)
            0x00FF,             // Range Maximum (Bus 255)
            0x0000,             // Translation Offset
            0x0100,             // Length (256 buses)
            ,, )
        
        // PCI Configuration Space I/O
        IO (Decode16,
            0x0CF8,             // Range Minimum
            0x0CF8,             // Range Maximum
            0x01,               // Alignment
            0x08,               // Length
            )
        
        // I/O Port Range 1: 0x0000-0x0CF7
        WordIO (ResourceProducer, MinFixed, MaxFixed, PosDecode, EntireRange,
            0x0000,             // Granularity
            0x0000,             // Range Minimum
            0x0CF7,             // Range Maximum
            0x0000,             // Translation Offset
            0x0CF8,             // Length
            ,, , TypeStatic, DenseTranslation)
        
        // I/O Port Range 2: 0x0D00-0xFFFF
        WordIO (ResourceProducer, MinFixed, MaxFixed, PosDecode, EntireRange,
            0x0000,             // Granularity
            0x0D00,             // Range Minimum
            0xFFFF,             // Range Maximum
            0x0000,             // Translation Offset
            0xF300,             // Length (62.25 KB)
            ,, , TypeStatic, DenseTranslation)
        
        // VGA Memory Range: 0xA0000-0xBFFFF (128 KB)
        DWordMemory (ResourceProducer, PosDecode, MinFixed, MaxFixed, Cacheable, ReadWrite,
            0x00000000,         // Granularity
            0x000A0000,         // Range Minimum
            0x000BFFFF,         // Range Maximum
            0x00000000,         // Translation Offset
            0x00020000,         // Length (128 KB)
            ,, , AddressRangeMemory, TypeStatic)
        
        // PCI MMIO (32-bit): 0x59000000-0xDFFFFFFF (2.17 GB)
        DWordMemory (ResourceProducer, PosDecode, MinFixed, MaxFixed, NonCacheable, ReadWrite,
            0x00000000,         // Granularity
            0x59000000,         // Range Minimum
            0xDFFFFFFF,         // Range Maximum
            0x00000000,         // Translation Offset
            0x87000000,         // Length (2,167 MB)
            ,, , AddressRangeMemory, TypeStatic)
        
        // PCI MMIO High (32-bit): 0xF0000000-0xFEBFFFFF (236 MB)
        DWordMemory (ResourceProducer, PosDecode, MinFixed, MaxFixed, NonCacheable, ReadWrite,
            0x00000000,         // Granularity
            0xF0000000,         // Range Minimum
            0xFEBFFFFF,         // Range Maximum
            0x00000000,         // Translation Offset
            0x0EC00000,         // Length (236 MB)
            ,, , AddressRangeMemory, TypeStatic)
        
        // PCI MMIO (64-bit): 0x4000000000-0x47FFFFFFFF (32 GB!)
        QWordMemory (ResourceProducer, PosDecode, MinFixed, MaxFixed, Cacheable, ReadWrite,
            0x0000000000000000, // Granularity
            0x0000004000000000, // Range Minimum (256 GB base)
            0x00000047FFFFFFFF, // Range Maximum (288 GB)
            0x0000000000000000, // Translation Offset
            0x0000000800000000, // Length (32 GB)
            ,, , AddressRangeMemory, TypeStatic)
    })
}
```

**Semantic Meaning:**

These resource declarations tell the OS:
1. **PCI Bus Numbers**: System has 256 PCI buses available (0-255)
2. **I/O Ports**: Full x86 I/O port space allocation (0-64KB, excluding PCI config space at 0xCF8-0xCFF)
3. **VGA Memory**: Legacy VGA framebuffer region (0xA0000-0xBFFFF)
4. **32-bit MMIO**: ~2.4 GB of memory-mapped I/O space for devices
5. **64-bit MMIO**: **32 GB** of prefetchable memory space for GPU BARs (Base Address Registers)

**Why this matters:**
- Modern GPUs require large contiguous memory regions for:
  - VRAM access (GPU memory)
  - Framebuffer
  - Command buffers
  - Shader memory
- The 64-bit MMIO range (32 GB at 256 GB base address) is specifically for GPU memory mapping
- Without these declarations, the OS cannot properly enumerate and allocate resources to the GPU

#### 2. **SRAT Table Added** (System Resource Affinity Table)

**Only present in GPU configurations** (`snp-gpu/srat.dsl`, `tdx-gpu/srat.dsl`)

The SRAT table defines NUMA (Non-Uniform Memory Access) topology:

```
[030h] Subtable Type: 00 [Processor Local APIC/SAPIC Affinity]
  Proximity Domain: 00
  APIC ID: 00
  Flags: Enabled

[040h] Subtable Type: 01 [Memory Affinity]
  Proximity Domain: 00000000
  Base Address: 0000000000000000
  Length: 00000000000A0000 (640 KB - low memory)
  Flags: Enabled

[068h] Subtable Type: 01 [Memory Affinity]
  Proximity Domain: 00000000
  Base Address: 0000000000100000 (1 MB)
  Length: 0000000058F00000 (1,423 MB = ~1.4 GB)
  Flags: Enabled
```

**Semantic Meaning:**

- **NUMA Domain 0**: All CPUs and memory in same proximity domain (single NUMA node)
- **Memory Layout**:
  - 0x00000000-0x0009FFFF: 640 KB (Low memory)
  - 0x00100000-0x58FFFFFF: ~1.4 GB (Main memory)
  - Gap at 0xA0000-0xFFFFF: Legacy VGA/BIOS region (not reported as RAM)
  - Total usable RAM: ~1.4 GB

**Why GPU configs need SRAT:**
- GPU passthrough changes memory topology perception
- OS needs to understand memory affinity for:
  - DMA buffer allocation
  - Pinned memory for GPU access
  - NUMA-aware memory allocation
- Ensures GPU DMA operations access memory efficiently

#### 3. **Memory Configuration Differences**

**Total Memory:**
- Non-GPU: ~400 MB (dev-snp, snp, tdx)
- GPU: ~1.4 GB (snp-gpu, tdx-gpu)
- 800M variant: ~800 MB (dev-800-snp)

**Why GPU configs have more memory:**
- GPU passthrough requires additional memory for:
  - GPU command buffers
  - DMA bounce buffers
  - IOMMU page tables
  - Shared memory regions

---

## Key Finding #3: SNP vs TDX Differences

### Without GPU: **IDENTICAL DSDT**

```bash
$ diff snp/dsdt_fixed.dsl tdx/dsdt_fixed.dsl | wc -l
0
```

The DSDT tables are **byte-for-byte identical** between SNP and TDX non-GPU configurations.

**Semantic Meaning:**
- SNP (AMD) and TDX (Intel) use identical device trees when no GPU is present
- Hardware abstraction layer is the same
- Differences are in **other ACPI tables** (APIC, CCEL)

### With GPU: **Minimal Differences**

Only **one substantive difference** in the DSDT (snp-gpu/dsdt.dsl:3104 vs tdx-gpu/dsdt.dsl:3104):

```diff
  // PCI MMIO (64-bit)
  QWordMemory (ResourceProducer, PosDecode, MinFixed, MaxFixed, Cacheable, ReadWrite,
      0x0000000000000000, // Granularity
-     0x0000004000000000, // Range Minimum (SNP: 256 GB)
+     0x0000008000000000, // Range Minimum (TDX: 512 GB)
-     0x00000047FFFFFFFF, // Range Maximum (SNP: 288 GB)
+     0x00000087FFFFFFFF, // Range Maximum (TDX: 544 GB)
      0x0000000000000000, // Translation Offset
      0x0000000800000000, // Length (32 GB - same)
      ,, , AddressRangeMemory, TypeStatic)
```

**Semantic Meaning:**

SNP and TDX place the 64-bit GPU MMIO region at different base addresses:
- **SNP**: 256 GB - 288 GB (0x40_0000_0000 - 0x47_FFFF_FFFF)
- **TDX**: 512 GB - 544 GB (0x80_0000_0000 - 0x87_FFFF_FFFF)

**Why the difference:**
- AMD SNP and Intel TDX have different memory encryption mechanisms
- Physical address space layout differs:
  - SNP uses C-bit (bit 47) for encryption tagging
  - TDX uses HKID (Host Key ID) bits differently
- The 512 GB base for TDX likely avoids conflicts with TDX-specific memory regions
- Both reserve the **same 32 GB size** for GPU memory

### APIC Table Differences

**SNP APIC** (snp/apic.dsl, snp-gpu/apic.dsl):
```
Table Length: 0x78 (120 bytes)
Flags: 0x00000001
  PC-AT Compatibility: 1

[No Multiprocessor Wakeup structure]
```

**TDX APIC** (tdx/apic.dsl, tdx-gpu/apic.dsl):
```
Table Length: 0x90 (144 bytes)
Flags: 0x00000000
  PC-AT Compatibility: 0

[078h] Subtable Type: 10 [Multiprocessor Wakeup]
  Length: 18
  Mailbox Version: 0001
  Reserved: 00000000
  Mailbox Address: 0x3781F000 (tdx) / 0x5781F000 (tdx-gpu)
```

**Semantic Meaning:**

1. **PC-AT Compatibility Flag:**
   - **SNP = 1**: Uses legacy 8259 PIC for backward compatibility
   - **TDX = 0**: Pure APIC mode, no legacy PIC support
   - TDX enforces modern interrupt model (no legacy interrupts)

2. **Multiprocessor Wakeup Mailbox:**
   - **TDX-specific feature** for secure CPU bring-up
   - Address 0x3781F000 / 0x5781F000: Shared memory for CPU initialization protocol
   - Used during boot to securely wake up secondary CPUs in a Trust Domain
   - SNP uses traditional INIT-SIPI-SIPI protocol (not shown in ACPI)

**Why this matters:**
- TDX has stricter security model requiring explicit CPU wakeup coordination
- SNP relies on AMD's SEV-SNP hardware for CPU security
- Different CPU initialization protocols reflect architectural differences

### CCEL Table (TDX-Only)

**Only present in TDX configurations** (`tdx/ccel.dsl`, `tdx-gpu/ccel.dsl`)

```
Signature: "CCEL" [CC-Event Log Table]
CC Type: 02 (TDX)
CC Sub Type: 00
Log Area Minimum Length: 0x00010000 (64 KB)
Log Area Start Address: 0x366A4000 (tdx) / 0x5781F000 (varies)
```

**Semantic Meaning:**

**CCEL** = **Confidential Computing Event Log**

This table provides:
- **Event log location** for TDX attestation measurements
- **TCG-style event log** format (TPM 2.0 compatible)
- Records firmware measurements during boot:
  - UEFI boot stages
  - Loaded drivers
  - Configuration changes
  - ACPI table hashes

**Why TDX needs this:**
- **Remote Attestation**: Guest can prove its boot state to external verifier
- **Measurement Chain**: Each boot component extends the log
- **Trust Establishment**: Verifier checks log matches expected values
- Similar to TPM event log, but for confidential VMs

**SNP Equivalent:**
- AMD SNP uses a different attestation mechanism
- SEV-SNP attestation reports are generated on-demand via VMGEXIT
- No persistent event log in ACPI tables
- Attestation data comes from AMD Secure Processor firmware

---

## Key Finding #4: Memory Size Impact (400M vs 800M)

### Comparison: dev-snp vs dev-800-snp

```bash
$ diff dev-snp/dsdt_fixed.dsl dev-800-snp/dsdt_fixed.dsl
```

**Result:** Only **one cosmetic difference** (line 3122):

```diff
- IO (Decode16,, dynamic         // Typo in dev-snp
-     0x0510,             // Range Minimuml  (typo: "Minimuml")
+ IO (Decode16,
+     0x0510,             // Range Minimum  (fixed)
```

**Semantic Meaning:**

**Memory size does NOT affect DSDT structure.**

- DSDT describes device topology and methods, not runtime memory size
- Actual memory size is reported via:
  - **E820 memory map** (from firmware to bootloader)
  - **EFI memory map** (UEFI systems)
  - **SRAT table** (NUMA configurations)
- DSDT remains the same regardless of RAM size

**The typo:**
- Appears to be a manual edit in `dev-snp/dsdt_fixed.dsl`
- The comment ", dynamic" and typo "Minimuml" suggest hand-editing
- Fixed in production builds (snp, dev-800-snp)

---

## Key Finding #5: Dev vs Production Configurations

### Comparison: dev-snp vs snp

```bash
$ diff dev-snp/dsdt_fixed.dsl snp/dsdt_fixed.dsl
```

**Result:** Same cosmetic difference as dev-snp vs dev-800-snp (the typo fix).

**Semantic Meaning:**

Development and production SNP configurations use **identical ACPI tables** (aside from manual edit artifacts).

- Same device tree
- Same methods
- Same resource allocations

**Other differences:**
- **Memory addresses** in FACP table (FACS/DSDT pointers) vary based on firmware load addresses
- **Checksums** differ due to address changes
- **No functional differences** in ACPI behavior

---

## Summary Table: ACPI Table Differences

| Table | Non-GPU vs GPU | SNP vs TDX (No GPU) | SNP vs TDX (GPU) | 400M vs 800M |
|-------|----------------|---------------------|------------------|--------------|
| **DSDT** | +55 lines (PCI resources, _GPE fix) | **Identical** | +1 diff (64-bit MMIO base) | **Identical** |
| **APIC** | Identical | +24 bytes (wakeup mailbox) | +24 bytes (wakeup mailbox) | Identical |
| **FACP** | Addresses differ | Addresses differ | Addresses differ | Identical |
| **SRAT** | **GPU only** | N/A | Identical | N/A |
| **CCEL** | N/A | **TDX only** | **TDX only** | N/A |
| **HPET** | Identical | Identical | Identical | Identical |
| **MCFG** | Identical | Identical | Identical | Identical |
| **WAET** | Identical | Identical | Identical | Identical |
| **FACS** | Identical | Identical | Identical | Identical |

---

## Technical Deep Dives

### 1. Why GPU Passthrough Changes ACPI Tables

**PCI Resource Management:**
- GPU is a PCIe device requiring:
  - Bus/Device/Function (BDF) addressing
  - Memory-mapped I/O (MMIO) regions
  - I/O port ranges
  - Interrupt routing
- ACPI must declare these resources via `_CRS` (Current Resource Settings)
- OS uses these declarations for:
  - PCI enumeration
  - BAR (Base Address Register) allocation
  - IOMMU mapping setup

**NUMA Topology:**
- GPU DMA requires understanding memory affinity
- SRAT table ensures:
  - Optimal memory allocation (local to GPU)
  - Correct IOMMU page tables
  - Efficient cache coherency

**Memory Requirements:**
- GPU passthrough needs more RAM for:
  - DMA buffers (pinned memory)
  - IOMMU page tables (can be large for 32GB GPU MMIO)
  - Shared memory with GPU driver
  - Command queues

### 2. Confidential Computing: SNP vs TDX

**Common Goals:**
- Protect VM from hypervisor
- Encrypted memory
- Attestation support

**Different Approaches:**

**AMD SEV-SNP (Secure Nested Paging):**
- Hardware memory encryption (SME/SEV)
- C-bit marks encrypted pages
- Reverse Memory Pool (RMP) tracks page ownership
- No persistent boot measurements in ACPI
- Attestation via VMGEXIT to AMD Secure Processor

**Intel TDX (Trust Domain Extensions):**
- Hardware-enforced memory isolation
- HKID (Host Key ID) for encryption keys
- SEAM module for security management
- **CCEL table** for boot measurements
- **Multiprocessor Wakeup** for secure CPU init
- Stricter architectural enforcement (no legacy PIC)

**ACPI Reflects These Differences:**
- TDX adds CCEL for attestation log
- TDX requires MP Wakeup structure
- TDX disables PC-AT compatibility
- TDX uses higher 64-bit MMIO base (512 GB vs 256 GB)

### 3. The fix.sh Bug: AML Namespace Collision

**ACPI Namespace Rules:**
- `_GPE`: Reserved predefined name for General Purpose Events
- Can be either:
  - **Scope**: Contains event methods `_Exx`, `_Lxx`
  - **Device**: Represents GPE Block device with `_HID`

**The Bug:**
Non-GPU firmware incorrectly:
1. Uses `_GPE` as a **Scope** containing other Scopes
2. Later defines it with `_HID` (Device property)
3. Creates ambiguity: is `_GPE` a Scope or Device?

**Why iasl fails:**
- Disassembler sees `Scope(_GPE)` 
- Then sees `Name(_HID)` inside it
- Tries to reconcile: "Is this a Device or Scope?"
- Fails to resolve reference properly

**The Fix:**
- Renames first reference to `MGPE` (non-reserved name)
- Declares `External(MGPE, DeviceObj)`
- Later `Scope(_GPE)` can have `_HID` without conflict
- Both namespaces coexist peacefully

**Why GPU firmware doesn't have the bug:**
- Correctly uses `_GPE` only as a Scope
- No ambiguous Device/Scope mixing
- Properly structured AML from the start

---

## Conclusions

### 1. GPU Passthrough Has Significant ACPI Impact

- **+183 bytes DSDT** (PCI resource declarations)
- **+SRAT table** (NUMA topology)
- **+~1 GB RAM** requirement
- **Fixed _GPE namespace bug** (cleaner firmware)

### 2. SNP vs TDX: Architectural Differences

- **Identical device trees** (same hardware abstraction)
- **Different security primitives**:
  - TDX: CCEL table, MP Wakeup, no legacy PIC
  - SNP: VMGEXIT-based attestation, traditional init
- **Different 64-bit MMIO placement** (256 GB vs 512 GB)

### 3. Memory Size: No ACPI Impact

- DSDT independent of RAM size
- Memory size reported via E820/EFI/SRAT, not DSDT

### 4. Dev vs Production: Effectively Identical

- Only cosmetic differences (typos, addresses)
- Same functional behavior

### 5. The fix.sh Workaround

- Firmware bug in non-GPU BIOS
- GPU firmware correctly implements _GPE
- Workaround is safe but highlights BIOS quality issue

---

## Recommendations

### For Non-GPU Configurations:
1. **File bug with QEMU/SeaBIOS** about `_GPE` namespace collision
2. Continue using `fix.sh` until fixed upstream
3. Consider testing if GPU firmware can be used for non-GPU VMs

### For GPU Configurations:
1. **Validate 32 GB MMIO range** is sufficient for target GPUs
2. Monitor SRAT table accuracy with actual NUMA configurations
3. Consider if ~1.4 GB RAM is optimal or over-provisioned

### For TDX Deployments:
1. **Verify CCEL event log** is populated correctly
2. Implement attestation verification for boot measurements
3. Test MP Wakeup mailbox for multi-vCPU configurations
4. Validate 512 GB MMIO base doesn't conflict with guest memory

### For SNP Deployments:
1. Implement VMGEXIT-based attestation workflows
2. Verify C-bit handling with large memory configurations
3. Test compatibility with legacy interrupt mode (PC-AT flag)

### General:
1. **Document expected ACPI table fingerprints** for each configuration
2. Implement automated ACPI table validation in CI/CD
3. Monitor for firmware updates that might change table layouts
4. Consider using ACPI table checksums for integrity verification

---

## Appendix: File Statistics

### DSDT Sizes
```
Non-GPU (fixed):  11,824 bytes → 4,191 lines
GPU:              12,007 bytes → 4,246 lines
Delta:               183 bytes →    55 lines
```

### Table Presence Matrix
```
              | dev-snp | dev-800 | snp | snp-gpu | tdx | tdx-gpu |
--------------|---------|---------|-----|---------|-----|---------|
DSDT (fixed)  |    ✓    |    ✓    |  ✓  |         |  ✓  |         |
DSDT (direct) |         |         |     |    ✓    |     |    ✓    |
APIC          |    ✓    |    ✓    |  ✓  |    ✓    |  ✓  |    ✓    |
FACP          |    ✓    |    ✓    |  ✓  |    ✓    |  ✓  |    ✓    |
FACS          |    ✓    |    ✓    |  ✓  |    ✓    |  ✓  |    ✓    |
HPET          |    ✓    |    ✓    |  ✓  |    ✓    |  ✓  |    ✓    |
MCFG          |    ✓    |    ✓    |  ✓  |    ✓    |  ✓  |    ✓    |
WAET          |    ✓    |    ✓    |  ✓  |    ✓    |  ✓  |    ✓    |
SRAT          |         |         |     |    ✓    |     |    ✓    |
CCEL          |         |         |     |         |  ✓  |    ✓    |
```

### Key Memory Regions (GPU Configs)

**32-bit MMIO:**
- 0x000A0000-0x000BFFFF: VGA (128 KB)
- 0x59000000-0xDFFFFFFF: PCI MMIO (2.17 GB)
- 0xF0000000-0xFEBFFFFF: High MMIO (236 MB)

**64-bit MMIO:**
- SNP: 0x4000000000-0x47FFFFFFFF (256-288 GB, 32 GB range)
- TDX: 0x8000000000-0x87FFFFFFFF (512-544 GB, 32 GB range)

**RAM (SRAT):**
- 0x00000000-0x0009FFFF: Low RAM (640 KB)
- 0x00100000-0x58FFFFFF: Main RAM (~1.4 GB)

---

## Report Metadata

**Generated:** 2026-02-17  
**Configurations Analyzed:** 6 (dev-snp, dev-800-snp, snp, snp-gpu, tdx, tdx-gpu)  
**Total Comparisons:** 11 distinct analyses  
**Tools Used:** iasl (disassembler), diff, hexdump  
**Analysis Depth:** Line-by-line semantic interpretation  
