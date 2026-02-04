#!/usr/bin/env bash
sed 's/\x14_GPE/\x14MGPE/g' dsdt.dat > dsdt_fixed.dat
