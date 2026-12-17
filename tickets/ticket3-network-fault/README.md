# Ticket 3 — Network Fault Diagnosis & Recovery (Linux & Windows)

## 1. The Request & Ticket Overview
The assignment required diagnosing and resolving two separate network connectivity faults across two isolated virtual machines on the 192.168.220.0/24 VMware NAT subnet, preserving authentic troubleshooting dead ends and verifying persistence across a full reboot:
- **Linux (Ubuntu Desktop, interface ens33):** Loss of external connectivity caused by a missing default gateway route (default via 192.168.220.2) in /etc/netplan/00-installer-config.yaml.
- **Windows (Windows 11, interface Ethernet0):** Loss of domain name resolution caused by an unreachable static DNS server (192.168.220.99) while IPv4 routing remained intact.

---

## 2. What Was Actually Needed

### Original Request (as received)
> From: Madina S. (Accounts)
> Subject: Internet not working on the new machines
>
> *"The intern cannot open the shared folder and says the internet is broken. I checked on my machine and everything is fine. Both new computers have the problem. It was working on Friday. Please fix today, we have reporting."*

### Where the Request Was Wrong or Misleading
- "Shared folder" vs. "the internet": The email treats a missing shared folder and "broken internet" as a single outage, without checking whether local network access, IP routing, or DNS failed. A user unable to reach a name-based resource often reports "the internet is broken" when the underlying fault is only DNS or a missing default gateway.
- "I checked on my machine and everything is fine": One working workstation only proves that the upstream gateway and external link are up. It does not rule out per-machine configuration faults on the two new VMs.
- "Both new computers have the problem": The wording implies a single shared root cause, but identical symptoms ("can't open things") masked two separate, machine-specific faults — a missing default route in Netplan on Linux (ens33) and a static unreachable DNS server (192.168.220.99) on Windows (Ethernet0).
- "It was working on Friday": This indicates a configuration change happened after Friday (not a hardware failure or ISP outage), pointing directly to local network settings rather than external infrastructure.

### What the Request Left Out
- The operating systems and hostnames of the two new machines (Ubuntu Desktop and Windows 11).
- Network interface names (ens33, Ethernet0), assigned IP addresses/subnet (192.168.220.0/24), expected gateway (192.168.220.2), and expected DNS source (DHCP / VMware forwarder).
- Whether IP-only connectivity (ping 8.8.8.8) worked or only name resolution (google.com) failed on each machine.
- Whether the issue was tested from the command line or only from a browser / file explorer.

### What I Assumed in Place of an Answer
- Because the email mentioned "reporting today" and asked for both new machines to be fixed, I assumed both VMs needed full, persistent network connectivity (surviving a reboot) restored to match their known-good baseline (192.168.220.0/24 with gateway 192.168.220.2) using the command line only (bash on Linux, CMD on Windows).
- I assumed the baseline configurations captured before the fault reflected the intended production state (static IP 192.168.220.150/24 with Netplan default route on Linux; DHCP addressing and DNS on Windows) rather than introducing hardcoded workarounds like 8.8.8.8 or manual runtime routes.

### What the Request Left Out
- Distinction Between Layer 3 Routing and DNS Name Resolution: Saying *"websites do not open"* does not specify whether raw IP packets can leave the local subnet (ping 8.8.8.8) or whether only hostname-to-IP lookup (nslookup google.com) is failing.
- Target OS, Interface, and Addressing Model: The request did not state which OS was affected, which network interface (ens33 on Linux vs. Ethernet0 on Windows) carried traffic, or whether the adapter used static Netplan YAML configuration versus DHCP.
- Prior Configuration State & Persistence Criteria: The request omitted whether recent manual edits were made to Netplan or Windows IPv4 properties, and did not explicitly remind that runtime fixes (ip route add) are lost on reboot unless persisted in configuration files.
- Boundary of the Fault (Guest OS vs. VMware Host Network): It was not specified whether the VMware virtual switch/NAT gateway (192.168.220.2) was healthy or whether the outage affected the entire 192.168.220.0/24 subnet.

### Where Initial / Surface Assumptions Were Wrong
- **"Both VMs share the same root cause because both fail ping google.com":** Treating both tickets as identical failures would lead to the wrong fix. On Linux, ping 8.8.8.8 failed immediately with Network is unreachable (Layer 3 missing default route). On Windows, ping -n 4 8.8.8.8 succeeded with 0% loss, proving routing worked and isolating the fault strictly to DNS (192.168.220.99).
- **"Running sudo ip route add default via 192.168.220.2 completes the Linux fix":** While this restored connectivity immediately in the active session, assuming the job was done would fail after a reboot because Netplan regenerates routes from /etc/netplan/00-installer-config.yaml.
- **"Running sudo netplan apply while the temporary route is active cleanly resets routing":** In reality, Netplan did not overwrite or clean up the manually added default route until sudo ip route del default was executed first to test the Netplan YAML in isolation.
- "DNS failure on Windows means the network adapter or default gateway is down": ipconfig /all and route print -4 showed a valid IPv4 address and working gateway; querying nslookup google.com 8.8.8.8 proved external DNS worked and only the configured adapter DNS (192.168.220.99) was unreachable.

### What Was Assumed in Place of Missing Information
- Healthy Hypervisor & NAT Gateway: Assumed the VMware virtual adapter was connected and the NAT gateway at 192.168.220.2 was forwarding external traffic properly, focusing investigation inside the guest OS configurations.
- - **Known-Good Subnet Layout (192.168.220.0/24):** Assumed Linux should retain its static host address 192.168.220.150/24 with default gateway 192.168.220.2, and Windows Ethernet0 should obtain both IPv4 and DNS settings dynamically via DHCP.
- Mandatory Post-Reboot Persistence: Assumed a valid resolution required proving clean configuration and working ping / nslookup after a full OS reboot (sudo reboot / GUI restart on Linux; shutdown /r /t 0 on Windows).

---

## 3. Decisions (Comparison of Alternatives)

| Decision Area | Chosen Approach | Alternatives Considered | Why Chosen / Trade-offs |
| :--- | :--- | :--- | :--- |
| Linux Fault Isolation | Test with runtime sudo ip route add default via 192.168.220.2 first, then edit /etc/netplan/00-installer-config.yaml and remove the manual route before netplan apply. | Alt A: Edit Netplan YAML directly without a runtime route test.<br>Alt B: Leave only the runtime ip route add command. | Alt A risks mixing YAML syntax errors with gateway reachability issues if ping still fails. Alt B does not survive a reboot. Testing at runtime isolated the fault in seconds, at the minor cost of needing sudo ip route del default before re-applying Netplan. |
| Windows DNS Recovery | Restore automatic DHCP DNS via netsh interface ip set dns name="Ethernet0" dhcp and reboot (shutdown /r /t 0). | Alt A: Set a hardcoded public DNS (8.8.8.8) via netsh.<br>Alt B: Change DNS properties manually in Windows Control Panel GUI. | Alt A fixes resolution temporarily but diverges from the DHCP baseline and bypasses VMware's local DNS forwarder. Alt B cannot be captured cleanly as reproducible commands in a text log. netsh restored the exact baseline and was self-documenting. |
| Diagnostic Evidence Format | Record raw terminal output as plain text (script on Linux, CMD output redirection to .txt on Windows) paired with a small set of milestone screenshots. | Alt A: Screenshots only (~30 images).<br>Alt B: Plain text logs only without screenshots. | Alt A makes terminal output unsearchable, bulky, and slow to audit. Alt B lacks visual proof of desktop states (such as the GUI session blocking sudo reboot). Combining text logs with key screenshots keeps evidence searchable and compact. |

---

## 4. What I Would Do Differently
- Start Plain-Text Session Recording Before Touching Anything: Instead of taking dozens of screenshots first and capturing text logs afterward, I would start script -a evidence/linux-evidence.txt on Linux and redirect CMD output (> evidence/windows-evidence.txt) on Windows from the very first baseline check so every command and error is recorded chronologically in text.
- Delete Temporary Runtime Routes Immediately After Hypothesis Confirmation: On Linux, right after ping -c 4 8.8.8.8 confirmed the missing default route was the culprit, I would immediately run sudo ip route del default before editing and running sudo netplan apply, avoiding the dead end where Netplan left the manual route untouched.
- **Verify GUI Session Blockers Before Running sudo reboot:** On Ubuntu Desktop, terminal sudo reboot was blocked by an active graphical session inhibitor; next time I would check active desktop prompts or trigger a clean reboot directly when working inside a GUI session.
- **Flush Windows Resolver Cache Right After netsh:** Running ipconfig /flushdns immediately after resetting Ethernet0 DNS to DHCP would clear cached negative lookup failures before running post-fix nslookup checks and rebooting.

---

## 5. Evidence
Command outputs are saved as searchable plain-text logs in evidence/, supported by key milestone screenshots showing the baseline, fault state, dead ends, and post-reboot verification:
- **evidence/linux-evidence.txt** — Plain-text Linux terminal transcript (script) capturing post-fix verification of ip route (default via 192.168.220.2 dev ens33 proto static), ping -c 4 8.8.8.8 (0% packet loss), ping -c 4 google.com (0% packet loss), the restored /etc/netplan/00-installer-config.yaml configuration, and ip addr (192.168.220.150/24 on ens33).
- **evidence/windows-evidence.txt** — Plain-text Windows CMD output capturing post-fix ipconfig /all (confirming DHCP enabled, IPv4 192.168.220.129, Default Gateway 192.168.220.2, and DNS Server 192.168.220.2), route print -4, ping, and nslookup checks.
- **Milestone Screenshots (evidence/linux-*.png & evidence/windows-*.png)** — Visual captures documenting the initial baseline, broken state (Network is unreachable on Linux; DNS timeout against 192.168.220.99 on Windows), intermediate diagnostic dead ends, and post-reboot state referenced in transcript-linux.md and transcript-windows.md.
