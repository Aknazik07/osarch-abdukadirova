# Ticket 3 — Windows Transcript (`Ethernet0` / Broken DNS)

## Environment & Baseline
- OS: Windows 11 (VMware virtual machine, user `aknaz`)
- Interface: `Ethernet0`
- Network / Subnet: `192.168.220.0/24`
- Working Baseline: IPv4 address and DNS server obtained properly, with working IP reachability (`8.8.8.8`) and name resolution (`google.com`).

## Introducing the Fault
Set a manual (static) incorrect DNS server address (`192.168.220.99`) on `Ethernet0` while leaving IPv4 routing intact.

Resulting symptoms:
- `ping -n 4 8.8.8.8` succeeded (IP connectivity and default gateway were working).
- `ping -n 4 google.com` failed with `Ping request could not find host google.com. Please check the name and try again.`
- `nslookup google.com` timed out against the broken DNS server `192.168.220.99`.

## Diagnosis & Fix
1. Inspected adapter configuration and routing table using `ipconfig /all` and `route print -4`, confirming `Ethernet0` had a valid IPv4 address/gateway but an unreachable DNS server (`192.168.220.99`).
2. Verified that IP routing worked (`ping -n 4 8.8.8.8`) and that DNS resolution was the specific failure by querying an external resolver directly:


```cmd
nslookup google.com 8.8.8.8
```
Direct lookup via 8.8.8.8 succeeded, isolating the issue to the configured DNS address on Ethernet0.
3. Restored automatic DNS assignment via DHCP on Ethernet0 and rebooted to ensure a clean state:
```cmd
netsh interface ip set dns name="Ethernet0" dhcp
shutdown /r /t 0
```
## Verification
After reboot with DHCP DNS restored on `Ethernet0`:
- `ipconfig /all` confirmed DNS servers are no longer set to `192.168.220.99`.
- `ping -n 4 8.8.8.8` succeeded with `0% loss`.
- `ping -n 4 google.com` resolved and replied with `0% loss`.
- `nslookup google.com` and `nslookup google.com 8.8.8.8` both returned valid answers.

## Evidence

Text command output is saved in `evidence/windows-evidence.txt`, alongside key screenshots in `evidence/`:

- `evidence/windows-evidence.txt`: CMD output for `ipconfig /all`, `route print -4`, `ping -n 4 8.8.8.8`, `ping -n 4 google.com`, `nslookup google.com`, and `nslookup google.com 8.8.8.8`
- `evidence/windows-00-baseline-ipconfig.png`: working baseline configuration on `Ethernet0`
- `evidence/windows-05-nslookup-8888.png`: timeout against `192.168.220.99` and successful lookup via `8.8.8.8`
- `evidence/windows-07-after-reboot.png`: DHCP DNS and `ping` / `nslookup` verified after reboot
