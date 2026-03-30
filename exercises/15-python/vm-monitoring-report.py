#!/usr/bin/env python3
"""
vm-monitoring-report.py
=======================
Queries all Azure VMs across one or more subscriptions, checks whether
Azure Monitor (the Log Analytics monitoring agent / AMA extension) is
enabled on each, and writes a CSV report.

Usage:
    # All subscriptions the logged-in identity can access
    python3 vm-monitoring-report.py

    # Specific subscriptions
    python3 vm-monitoring-report.py --subscriptions sub-id-1 sub-id-2

    # Custom output file
    python3 vm-monitoring-report.py --output /tmp/report.csv

Prerequisites:
    pip install azure-identity azure-mgmt-compute azure-mgmt-subscription
    az login  (or set AZURE_CLIENT_ID / AZURE_TENANT_ID / AZURE_CLIENT_SECRET)
"""

import argparse
import csv
import logging
import sys
from dataclasses import dataclass, fields
from datetime import datetime, timezone
from pathlib import Path
from typing import Iterator

from azure.identity import DefaultAzureCredential
from azure.mgmt.compute import ComputeManagementClient
from azure.mgmt.subscription import SubscriptionClient

# ── Logging ───────────────────────────────────────────────────────────────────
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s  %(levelname)-8s  %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
)
log = logging.getLogger(__name__)

# ── Extensions that indicate monitoring is configured ─────────────────────────
# AMA = Azure Monitor Agent (modern, replaces MMA/OMS)
# MMA = Microsoft Monitoring Agent (legacy Log Analytics agent)
MONITORING_EXTENSIONS = {
    "AzureMonitorLinuxAgent",
    "AzureMonitorWindowsAgent",
    "MicrosoftMonitoringAgent",     # legacy Linux
    "MMAExtension",                 # legacy Windows
    "OmsAgentForLinux",             # legacy Linux
    "OMSExtension",                 # legacy Windows
}


@dataclass
class VMRecord:
    """One row in the output CSV."""
    subscription_id:   str
    subscription_name: str
    resource_group:    str
    vm_name:           str
    location:          str
    os_type:           str
    vm_size:           str
    power_state:       str
    monitoring_agent:  str    # name of the installed agent, or "None"
    monitoring_status: str    # "Enabled" | "Not enabled"
    tags:              str    # JSON-like string of key=value pairs


def iter_subscriptions(
    client: SubscriptionClient,
    subscription_ids: list[str] | None,
) -> Iterator[tuple[str, str]]:
    """Yield (subscription_id, subscription_name) pairs."""
    if subscription_ids:
        for sub_id in subscription_ids:
            sub = client.subscriptions.get(sub_id)
            yield sub.subscription_id, sub.display_name
    else:
        for sub in client.subscriptions.list():
            if sub.state == "Enabled":
                yield sub.subscription_id, sub.display_name


def get_power_state(vm) -> str:
    """Extract power state from instance_view statuses."""
    if vm.instance_view and vm.instance_view.statuses:
        for status in vm.instance_view.statuses:
            if status.code and status.code.startswith("PowerState/"):
                return status.code.split("/", 1)[1]
    return "unknown"


def get_monitoring_info(vm) -> tuple[str, str]:
    """Return (agent_name, status) for the VM."""
    if not vm.resources:
        return "None", "Not enabled"

    for ext in vm.resources:
        ext_type = (ext.virtual_machine_extension_type or "").strip()
        if ext_type in MONITORING_EXTENSIONS:
            provisioning = (ext.provisioning_state or "").lower()
            status = "Enabled" if provisioning == "succeeded" else f"Partial ({provisioning})"
            return ext_type, status

    return "None", "Not enabled"


def format_tags(tags: dict | None) -> str:
    if not tags:
        return ""
    return "; ".join(f"{k}={v}" for k, v in sorted(tags.items()))


def collect_vm_records(
    credential,
    subscription_ids: list[str] | None,
) -> list[VMRecord]:
    sub_client = SubscriptionClient(credential)
    records: list[VMRecord] = []

    for sub_id, sub_name in iter_subscriptions(sub_client, subscription_ids):
        log.info("Processing subscription: %s (%s)", sub_name, sub_id)
        compute = ComputeManagementClient(credential, sub_id)

        try:
            # expand=instanceView gives power state; expand=extensions gives installed extensions
            vms = list(
                compute.virtual_machines.list_all(
                    expand="instanceView,extensions"
                )
            )
        except Exception as exc:
            log.warning("Failed to list VMs in %s: %s", sub_id, exc)
            continue

        log.info("  Found %d VMs", len(vms))

        for vm in vms:
            # Parse resource group from the VM's ID
            # ID format: /subscriptions/{sub}/resourceGroups/{rg}/providers/...
            parts = (vm.id or "").split("/")
            rg = parts[4] if len(parts) > 4 else "unknown"

            power_state = get_power_state(vm)
            agent_name, monitoring_status = get_monitoring_info(vm)

            os_type = "unknown"
            if vm.storage_profile and vm.storage_profile.os_disk:
                os_type = str(vm.storage_profile.os_disk.os_type or "unknown")

            records.append(
                VMRecord(
                    subscription_id=sub_id,
                    subscription_name=sub_name,
                    resource_group=rg,
                    vm_name=vm.name or "",
                    location=vm.location or "",
                    os_type=os_type,
                    vm_size=vm.hardware_profile.vm_size if vm.hardware_profile else "",
                    power_state=power_state,
                    monitoring_agent=agent_name,
                    monitoring_status=monitoring_status,
                    tags=format_tags(vm.tags),
                )
            )

    return records


def write_csv(records: list[VMRecord], output_path: Path) -> None:
    column_names = [f.name for f in fields(VMRecord)]
    with output_path.open("w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=column_names)
        writer.writeheader()
        for record in records:
            writer.writerow(
                {f.name: getattr(record, f.name) for f in fields(record)}
            )


def print_summary(records: list[VMRecord]) -> None:
    total = len(records)
    enabled = sum(1 for r in records if r.monitoring_status == "Enabled")
    not_enabled = total - enabled

    print("\n=== Monitoring Coverage Summary ===")
    print(f"Total VMs:       {total}")
    print(f"Monitoring ON:   {enabled}  ({enabled/total*100:.1f}%)" if total else "")
    print(f"Monitoring OFF:  {not_enabled}  ({not_enabled/total*100:.1f}%)" if total else "")

    if not_enabled:
        print("\nVMs without monitoring agent:")
        for r in records:
            if r.monitoring_status != "Enabled":
                print(f"  [{r.subscription_name}] {r.resource_group}/{r.vm_name} ({r.location}, {r.power_state})")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Report Azure VM monitoring agent coverage across subscriptions"
    )
    parser.add_argument(
        "--subscriptions",
        nargs="+",
        metavar="SUB_ID",
        help="Subscription IDs to scan (default: all accessible subscriptions)",
    )
    parser.add_argument(
        "--output",
        default=f"vm-monitoring-report-{datetime.now(timezone.utc).strftime('%Y%m%d-%H%M%S')}.csv",
        help="Output CSV file path",
    )
    args = parser.parse_args()

    output_path = Path(args.output)

    log.info("Authenticating with DefaultAzureCredential...")
    # DefaultAzureCredential tries: env vars → workload identity → managed identity → az CLI
    credential = DefaultAzureCredential()

    log.info("Collecting VM data...")
    records = collect_vm_records(credential, args.subscriptions)

    if not records:
        log.warning("No VMs found.")
        return 0

    write_csv(records, output_path)
    log.info("Report written to: %s  (%d rows)", output_path, len(records))

    print_summary(records)
    return 0


if __name__ == "__main__":
    sys.exit(main())
