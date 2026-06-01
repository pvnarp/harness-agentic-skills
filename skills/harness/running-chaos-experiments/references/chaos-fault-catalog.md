# Chaos fault catalog

Common faults supported by Harness Chaos Engineering. Faults are the actual disruptive actions an experiment performs (kill a pod, throttle CPU, drop packets, etc.). This is a quick-pick list  -  the authoritative catalog is `harness:harness_list resource_type=chaos_fault` against your tenant.

## Contents

- [Discovery](#discovery)
- [Faults by category (Kubernetes)](#faults-by-category-kubernetes)
  - [Pod-level](#pod-level)
  - [Container-level](#container-level)
  - [Node-level](#node-level)
  - [Kubernetes resource-level](#kubernetes-resource-level)
- [Faults by category (Cloud)](#faults-by-category-cloud)
  - [AWS](#aws)
  - [GCP](#gcp)
  - [Azure](#azure)
- [Faults by category (Linux / Windows infra)](#faults-by-category-linux-windows-infra)
- [Common runtime variables](#common-runtime-variables)
- [Picking a fault](#picking-a-fault)
- [Templates vs raw faults](#templates-vs-raw-faults)
- [See also](#see-also)

## Discovery

```
# All faults (paginated)
harness:harness_list resource_type=chaos_fault
  org_id=<org> project_id=<project>

# Filter by infrastructure type
harness:harness_list resource_type=chaos_fault
  filters.infrastructure_type=Kubernetes

# Filter by category
harness:harness_list resource_type=chaos_fault
  filters.category=pod         # comma-separated for multiple

# Search by name substring
harness:harness_list resource_type=chaos_fault
  filters.search=delete

# Get one fault's details (variables, applicable infras)
harness:harness_get resource_type=chaos_fault
  resource_id=<fault-id>

# Get the fault's runtime variables
harness:harness_execute resource_type=chaos_fault action=get_variables
  resource_id=<fault-id>

# Get the raw YAML template
harness:harness_execute resource_type=chaos_fault action=get_yaml
  resource_id=<fault-id>
```

## Faults by category (Kubernetes)

### Pod-level

| Fault | What it does | Use case |
|-------|--------------|----------|
| `pod-delete` | Kill pods | Test pod recovery / restart strategy |
| `pod-cpu-hog` | Stress pod CPU | Test throttling and HPA scaling |
| `pod-memory-hog` | Consume pod memory | Test OOMKilled handling |
| `pod-network-loss` | Drop packets at pod | Test retries and circuit breakers |
| `pod-network-latency` | Add latency at pod | Test timeouts and SLOs |
| `pod-network-corruption` | Corrupt packets | Test error handling |
| `pod-network-duplication` | Duplicate packets | Test idempotency |
| `pod-io-stress` | Stress disk I/O | Test storage performance |
| `pod-dns-error` | Block DNS | Test DNS failure handling |
| `pod-dns-spoof` | Spoof DNS responses | Test response validation |
| `pod-http-latency` | Add HTTP latency | Layer-7 latency tests |
| `pod-http-status-code` | Force HTTP status codes | Test error code handling |
| `pod-http-modify-body` | Modify HTTP response body | Test schema validation |
| `pod-http-modify-header` | Modify HTTP headers | Test header-dependent logic |
| `pod-autoscaler` | Scale replicas | Test scaling behavior |

### Container-level

| Fault | What it does |
|-------|--------------|
| `container-kill` | Kill container in a pod (without killing pod) |
| `disk-fill` | Fill container disk |

### Node-level

| Fault | What it does |
|-------|--------------|
| `node-drain` | Drain a Kubernetes node |
| `node-cpu-hog` | Stress node CPU |
| `node-memory-hog` | Consume node memory |
| `node-io-stress` | Stress node disk |
| `node-poweroff` | Power off a node (cloud provider integration) |
| `node-restart` | Restart a node |
| `node-taint` | Taint a node, evict pods |

### Kubernetes resource-level

| Fault | What it does |
|-------|--------------|
| `k8s-pod-delete-by-label` | Delete pods matching a label selector |
| `k8s-service-port-forward` | Manipulate service port |
| `k8s-namespace-pause` | Pause all pods in a namespace |
| `k8s-resource-loss` | Delete a Kubernetes resource (configmap, service, etc.) |

## Faults by category (Cloud)

### AWS

| Fault | What it does |
|-------|--------------|
| `aws-ec2-stop` | Stop EC2 instances |
| `aws-ec2-start` | Start EC2 instances |
| `aws-ec2-reboot` | Reboot EC2 instances |
| `aws-ec2-terminate` | Terminate EC2 instances |
| `aws-ec2-cpu-hog` | Stress CPU on EC2 (via SSM) |
| `aws-ec2-network-loss` | Drop packets on EC2 |
| `aws-ecs-task-stop` | Stop ECS tasks |
| `aws-ecs-update-service` | Update ECS service definition |
| `aws-eks-pod-delete` | Delete pods on EKS |
| `aws-rds-instance-reboot` | Reboot RDS instances |
| `aws-rds-instance-stop` | Stop RDS instances |
| `aws-rds-failover` | Trigger RDS failover |
| `aws-lambda-function-timeout` | Force Lambda timeout |
| `aws-lambda-function-error` | Force Lambda errors |
| `aws-az-blackhole` | Black-hole an availability zone |

### GCP

| Fault | What it does |
|-------|--------------|
| `gcp-vm-kill` | Stop GCP VMs |
| `gcp-vm-reset` | Reset GCP VMs |
| `gcp-vm-network-loss` | Network loss on GCP VMs |
| `gcp-vm-cpu-hog` | Stress CPU on GCP VMs |
| `gcp-gke-pod-delete` | Delete pods on GKE |

### Azure

| Fault | What it does |
|-------|--------------|
| `azure-vm-stop` | Stop Azure VMs |
| `azure-vm-restart` | Restart Azure VMs |
| `azure-aks-pod-delete` | Delete pods on AKS |

## Faults by category (Linux / Windows infra)

| Fault | What it does |
|-------|--------------|
| `process-kill` | Kill a process by name or PID |
| `cpu-hog` | Stress host CPU |
| `memory-hog` | Consume host memory |
| `network-loss` | Drop packets at the host |
| `network-latency` | Add latency at the host |
| `disk-fill` | Fill host disk |
| `service-stop` | Stop a systemd service |

## Common runtime variables

Faults declare runtime variables you can override. Most pod faults accept:

| Variable | Default | Purpose |
|----------|---------|---------|
| `TOTAL_CHAOS_DURATION` | 60 | Seconds the fault runs |
| `CHAOS_INTERVAL` | 10 | Seconds between fault iterations |
| `PODS_AFFECTED_PERC` | 0 (= all) | % of matching pods to affect |
| `RAMP_TIME` | 0 | Soak time before fault begins |
| `FORCE` | "false" | Force-kill (skip graceful shutdown) |

CPU/memory faults additionally accept:

| Variable | Purpose |
|----------|---------|
| `CPU_CORES` | Number of cores to stress |
| `CPU_LOAD` | % load per core (default 100) |
| `MEMORY_CONSUMPTION` | MB to consume |

Network faults accept:

| Variable | Purpose |
|----------|---------|
| `NETWORK_INTERFACE` | Interface to disrupt (default `eth0`) |
| `NETWORK_LATENCY` | ms to inject |
| `PACKET_LOSS_PERCENTAGE` | % packets to drop |
| `DESTINATION_HOSTS` | Comma-separated targets |
| `DESTINATION_IPS` | Comma-separated IPs |

Discover the full variable list per fault via:

```
harness:harness_execute resource_type=chaos_fault action=get_variables
  resource_id=<fault-id>
```

Returns four groups: `variables`, `faultAuthentication`, `faultTargets`, `faultTunable`  -  each with name, value, type, description, and required flag.

## Picking a fault

| If you want to test... | Start with |
|-----------------------|------------|
| Pod recovery | `pod-delete` |
| HPA / autoscaling | `pod-cpu-hog` |
| Memory limits | `pod-memory-hog` |
| Network reliability | `pod-network-loss`, `pod-network-latency` |
| Layer-7 retries | `pod-http-latency`, `pod-http-status-code` |
| Storage perf | `pod-io-stress` |
| Node failure handling | `node-drain` |
| Cloud instance failure | `aws-ec2-stop`, `gcp-vm-kill`, `azure-vm-stop` |
| Database failover | `aws-rds-failover`, RDS `*-reboot` |
| AZ-level failure | `aws-az-blackhole` |

## Templates vs raw faults

For faster onboarding, use `chaos_experiment_template` to clone a pre-built experiment that includes a fault + a probe. List templates:

```
harness:harness_list resource_type=chaos_experiment_template
```

Then `harness:harness_execute resource_type=chaos_experiment_template action=create_from_template` to clone one. See `/running-chaos-experiments` skill for the full flow.

## See also

- `/running-chaos-experiments` skill  -  full discover -> author -> run -> inspect flow
- Harness MCP `mcp-tools-cheatsheet.md`  -  generic tool reference
