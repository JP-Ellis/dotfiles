---
name: grafana-eng
description: Use when engineering work touches Grafana Labs infrastructure or process, such as deployment_tools, Tanka, Terraform, Flux, Argo rollouts, alerting, on-call, escalations, tenant limits, Vault, dev clusters, CVEs or Go dependency bumps.
---

# Grafana engineering index

Skills from `grafana/ai-kit`, cloned at `~/src/grafana/ai-kit`. Read the matching `SKILL.md` and follow it. Paths inside a skill are relative to its own folder.

For `deployment_tools` work, check the checkout at `~/src/grafana/deployment_tools` first: its `.agents/skills/` and `docs/` are more current than ai-kit and win where they disagree. `.agents/skills/flux` covers Flux reconciliation failures, and `.agents/skills/loki-*` covers Loki operations.

Base path: `~/src/grafana/ai-kit/plugins/grafana-engineering/skills/<name>/SKILL.md`

| Name | Read it for |
|---|---|
| `contributing-to-deployment-tools` | PR and commit conventions, Makefile layout, review process in `deployment_tools` |
| `deployment-rules` | Safe Tanka, Terraform and Flux changes to clusters |
| `flux-cd` | How changes reach clusters, why one has not applied, emergency override |
| `continuous-deployment` | Argo Workflows, waves, CD pipeline setup |
| `terraform-at-grafana` | Terraform layout, lock files, Atlantis |
| `alerting-in-deployment-tools` | Alert rules, routing, muting, tenant alerting limits, delivery debugging |
| `on-call-primer` | Schedules, shadowing, paging policy, handoff |
| `escalation-lookup` | Ticket, org and stack IDs from a support-escalations issue |
| `reviewing-limits-changes` | Reviewing tenant limit PRs. For Loki, prefer `loki-review-limit-increase` in `deployment_tools` |
| `vault-secrets` | Vault mounts, External Secrets, CI secrets |
| `dev-cluster-override` | Running a custom build in a dev cluster |
| `dependency-bump-context` | Impact of a Go, Python or JavaScript dependency bump PR |
| `fix-vuln-obs-cves` | Fixing CVEs tracked in Vulnerability Observability |

For anything else, list the folders under `skills/`. There are about 80.

Update with `git -C ~/src/grafana/ai-kit pull --ff-only`.
