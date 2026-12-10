# Lenovo battery dates

Read the Lenovo Energy Management date fields only on Lenovo systems with one
unambiguous internal battery. The existing Windows manufacture date takes
precedence. Reject invalid/future values, contradictory dates, and ambiguous
vendor packets. Show Lenovo first-use date explicitly as battery first use,
never as a PC first power-on. Device access and command are read-only; do
not install a driver, elevate, change power settings, or read serials.

Lenovo publishes the Energy Management driver for IdeaPad 5 2-in-1 14AHP9:
https://support.lenovo.com/us/en/downloads/ds567452-lenovo-energy-management-for-windows-11-64-bit-ideapad-5-2-in-1-14ahp9-ideapad-5-2-in-1-16ahp9

Wire-format reference for the battery query (independent implementation):
https://github.com/BartoszCichecki/LenovoLegionToolkit/tree/63c173024495bae37283e247f11953a09f79ba11/LenovoLegionToolkit.Lib
