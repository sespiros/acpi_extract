/*
 * Intel ACPI Component Architecture
 * AML/ASL+ Disassembler version 20250807 (64-bit version)
 * Copyright (c) 2000 - 2025 Intel Corporation
 *
 * Disassembling to symbolic ASL+ operators
 *
 * Disassembly of dsdt_fixed.dat
 *
 * Original Table Header:
 *     Signature        "DSDT"
 *     Length           0x00002E30 (11824)
 *     Revision         0x01 **** 32-bit table (V1), no 64-bit math support
 *     Checksum         0xBC **** Incorrect checksum, should be 0xCE
 *     OEM ID           "BOCHS "
 *     OEM Table ID     "BXPC    "
 *     OEM Revision     0x00000001 (1)
 *     Compiler ID      "BXPC"
 *     Compiler Version 0x00000001 (1)
 */
DefinitionBlock ("", "DSDT", 1, "BOCHS ", "BXPC    ", 0x00000001)
{
    External (MGPE, DeviceObj)

    // SPYROS qemu build_dbg_aml fixed

    Scope (_SB)
    {
        Device (PCI0)
        {
            // SPYROS qemu build_pci_host_bridge_osc_method fixed (enable_native_pcie_hotplug=false)

            // SPYROS qemu build_pci_bridge_edsm fixed
        }

        // SPYROS qemu if mcfg, build_q35_dram_controller, dynamic most likely
    }

    // SPYROS no smi_on_cpuhp

    // SPYROS build_acpi_pci_hotplug
    Scope (_SB.PCI0)
    {
        // SPYROS note all OperationRegion calls depend on pcihp_addr
        // which is an argument

        // SPYROS aml_pci_pdsm
    }
    // SPYROS build_acpi_pci_hotplug END

    // SPYROS build_q35_pci0_int

    Scope (_SB)
    {
        Scope (PCI0)
        {
            // SPYROS build_q35_routing_table("LNK")
            // SPYROS build_q35_routing_table("GSA")
        }

        // SPYROS build_irq_status_method

        // SPYROS build_iqcr_method(false)

        // SPYROS build_link_dev("LNKA")
        // SPYROS build_link_dev("LNKB")
        // SPYROS build_link_dev("LNKC")
        // SPYROS build_link_dev("LNKD")
        // SPYROS build_link_dev("LNKE")
        // SPYROS build_link_dev("LNKF")
        // SPYROS build_link_dev("LNKG")
        // SPYROS build_link_dev("LNKH")

        // SPYROS build_link_dev("GSIA")
        // SPYROS build_link_dev("GSIB")
        // SPYROS build_link_dev("GSIC")
        // SPYROS build_link_dev("GSID")
        // SPYROS build_link_dev("GSIE")
        // SPYROS build_link_dev("GSIF")
        // SPYROS build_link_dev("GSIG")
        // SPYROS build_link_dev("GSIH")
    }

    Scope (_SB)
    {
        // SPYROS build_hpet_aml
    }

    // SPYROS no call to build_vmbus_device_aml

    // SPYROS build_cpus_aml, dynamic
    // SPYROS note (many variables)
    Scope (_SB)
    {
        Device (\_SB.CPUS)
        {
            // CPU_NOTIFY_METHOD (defined in hw/acpi/cpu.c)
            // CPU_STS_METHOD
            // CPU_STS_METHOD
            // CPU_EJECT_METHOD
            // CPU_SCAN_METHOD
            // CPU_OST_METHOD

            // SPYROS note apparently only one processor in this list
        }
    }

    // SPYROS build_memory_hotplug_aml (not here, probably disabled)

    // SPYROS no mention of acpi0017 qemuA

    // SPYROS a bunch of tables missing here because we patch them out

    Scope (_GPE)
    {
        // SPYROS search for "GPE0 block resources"

        // SPYROS build_append_pcihp_resources
    }

    Scope (\)
    {
        // SPYROS search for create S3_
    }

    Scope (\_SB.PCI0)
    {
        // SPYROS fw_cfg_add_acpi_dsdt
    }

    Scope (\_SB)
    {
        Scope (PCI0)
        {
            // SPYROS build_append_pci_bus_devices
            // SPYROS build_append_pcihp_slots
            // device S00
            // device S08
            // ...

            Device (S10)
            {
                // SPYROS that's a big one
            }

            Device (S18)
            {
                Name (_ADR, 0x00030000)  // _ADR: Address
            }

            Device (S20)
            {
                Name (_ADR, 0x00040000)  // _ADR: Address
            }

            Device (S28)
            {
                Name (_ADR, 0x00050000)  // _ADR: Address
            }

            Device (S30)
            {
                Name (_ADR, 0x00060000)  // _ADR: Address
            }

            Device (S38)
            {
                Name (_ADR, 0x00070000)  // _ADR: Address
            }

            Device (S40)
            {
                Name (_ADR, 0x00080000)  // _ADR: Address
            }

            Device (SF8)
            {
                Name (_ADR, 0x001F0000)  // _ADR: Address
                OperationRegion (PIRQ, PCI_Config, 0x60, 0x0C)
                Scope (\_SB)
                {
                    Field (PCI0.SF8.PIRQ, ByteAcc, NoLock, Preserve)
                    {
                        PRQA,   8,
                        PRQB,   8,
                        PRQC,   8,
                        PRQD,   8,
                        Offset (0x08),
                        PRQE,   8,
                        PRQF,   8,
                        PRQG,   8,
                        PRQH,   8
                    }
                }

                // SPYROS (auto-discovered?) i8041_build_aml

                // SPYROS (auto-discovered?) rtc_build_aml
            }

            Device (SFA)
            {
                Name (_ADR, 0x001F0002)  // _ADR: Address
            }

            Device (SFB)
            {
                Name (_ADR, 0x001F0003)  // _ADR: Address
            }
        } == 0
     }

    // SPYROS qemu sgx_epc.size == 0

    // SPYROS build_append_notification_callback

    // SPYROS end of build_dsdt
}
