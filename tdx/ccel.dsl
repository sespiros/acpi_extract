/*
 * Intel ACPI Component Architecture
 * AML/ASL+ Disassembler version 20250807 (64-bit version)
 * Copyright (c) 2000 - 2025 Intel Corporation
 * 
 * Disassembly of ccel.dat
 *
 * ACPI Data Table [CCEL]
 *
 * Format: [HexOffset DecimalOffset ByteLength]  FieldName : FieldValue (in hex)
 */

[000h 0000 004h]                   Signature : "CCEL"    [CC-Event Log Table]
[004h 0004 004h]                Table Length : 00000038
[008h 0008 001h]                    Revision : 01
[009h 0009 001h]                    Checksum : 15
[00Ah 0010 006h]                      Oem ID : "INTEL "
[010h 0016 008h]                Oem Table ID : "EDK2    "
[018h 0024 004h]                Oem Revision : 00000002
[01Ch 0028 004h]             Asl Compiler ID : "    "
[020h 0032 004h]       Asl Compiler Revision : 01000013

[024h 0036 001h]                     CC Type : 02
[025h 0037 001h]                 CC Sub Type : 00
[026h 0038 002h]                    Reserved : 0000
[028h 0040 008h]     Log Area Minimum Length : 0000000000010000
[030h 0048 008h]      Log Area Start Address : 00000000366A4000

Raw Table Data: Length 56 (0x38)

    0000: 43 43 45 4C 38 00 00 00 01 15 49 4E 54 45 4C 20  // CCEL8.....INTEL 
    0010: 45 44 4B 32 20 20 20 20 02 00 00 00 20 20 20 20  // EDK2    ....    
    0020: 13 00 00 01 02 00 00 00 00 00 01 00 00 00 00 00  // ................
    0030: 00 40 6A 36 00 00 00 00                          // .@j6....
