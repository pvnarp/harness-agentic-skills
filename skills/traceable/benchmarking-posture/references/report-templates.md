# Posture Benchmarking - Report Templates

Output templates referenced from the parent [`SKILL.md`](../../SKILL.md). These provide the canonical shape for environment comparison, time-based trend, and multi-environment scorecard reports.

## Contents

- [Template 1: Environment Comparison Table](#template-1-environment-comparison-table)
- [Template 2: Time-Based Trend Report](#template-2-time-based-trend-report)
- [Template 3: Multi-Environment Scorecard](#template-3-multi-environment-scorecard)

## Template 1: Environment Comparison Table

```
## Security Posture Comparison: [Env A] vs [Env B]
### Time Window: [startTime] to [endTime]

| Metric                          | [Env A]     | [Env B]     | Delta       |
|---------------------------------|-------------|-------------|-------------|
| **API Surface**                 |             |             |             |
| Total APIs                      | 150         | 320         | -           |
| Total Services                  | 12          | 28          | -           |
| **Exposure**                    |             |             |             |
| Shadow APIs (%)                 | 45 (30.0%)  | 20 (6.3%)   | Env A worse |
| External APIs (%)               | 30 (20.0%)  | 80 (25.0%)  | Env B worse |
| Unauthenticated APIs (%)        | 25 (16.7%)  | 15 (4.7%)   | Env A worse |
| **Data Risk**                   |             |             |             |
| PII-Handling APIs (%)           | 60 (40.0%)  | 150 (46.9%) | Env B worse |
| **Vulnerabilities (Open)**      |             |             |             |
| Critical                        | 12          | 3           | Env A worse |
| High                            | 28          | 15          | Env A worse |
| Medium                          | 95          | 180         | Env B worse |
| Low                             | 40          | 120         | Env B worse |
| Vuln Density (weighted/API)     | 3.1         | 1.8         | Env A worse |
| **Risk**                        |             |             |             |
| Mean Risk Score                 | 42.5        | 28.3        | Env A worse |
| HIGH/CRITICAL Risk APIs         | 18          | 8           | Env A worse |
| **Threat Activity**             |             |             |             |
| Active Threats                  | 22          | 45          | Env B worse |
| High/Critical Threats           | 5           | 8           | Env B worse |
| Blocked %                       | 60%         | 85%         | Env A worse |
| **Composite Score**             |             |             |             |
| Posture Score                   | 52 (F)      | 74 (C)      | Env A worse |
|   Exposure Sub-Score            | 33          | 75          |             |
|   Data Risk Sub-Score           | 60          | 60          |             |
|   Vulnerability Sub-Score       | 50          | 70          |             |
|   Risk Sub-Score                | 58          | 72          |             |
|   Threat Sub-Score              | 60          | 80          |             |
|   Hygiene Sub-Score             | 70          | 85          |             |

### Key Findings
1. **[Env A] has 5x more shadow APIs proportionally**: 30% shadow rate vs 6.3%. This is the largest posture gap.
2. **[Env A] has 4x more critical vulnerabilities**, driving its lower vulnerability sub-score.
3. **[Env B] has better threat blocking**: 85% block rate vs 60%, indicating stronger policy enforcement.

### Recommendations
1. Prioritize shadow API documentation and governance in [Env A].
2. Remediate the 12 critical vulnerabilities in [Env A] as the highest-impact action.
3. Review and strengthen blocking policies in [Env A] to match [Env B]'s 85% block rate.
```

## Template 2: Time-Based Trend Report

```
## Security Posture Trend: [Environment]
### Comparing: [Period A label] vs [Period B label]

| Metric                          | [Period A]  | [Period B]  | Change      | Direction   |
|---------------------------------|-------------|-------------|-------------|-------------|
| Total APIs                      | 140         | 150         | +10 (+7.1%) | GROWING     |
| Shadow APIs                     | 50          | 45          | -5 (-10.0%) | IMPROVING   |
| Shadow %                        | 35.7%       | 30.0%       | -5.7pp      | IMPROVING   |
| External APIs                   | 28          | 30          | +2 (+7.1%)  | STABLE      |
| Unauthenticated APIs            | 30          | 25          | -5 (-16.7%) | IMPROVING   |
| PII APIs                        | 55          | 60          | +5 (+9.1%)  | GROWING     |
| Critical Vulns                  | 18          | 12          | -6 (-33.3%) | IMPROVING   |
| High Vulns                      | 35          | 28          | -7 (-20.0%) | IMPROVING   |
| Total Open Vulns                | 200         | 175         | -25 (-12.5%)| IMPROVING   |
| Vuln Density                    | 4.2         | 3.1         | -1.1        | IMPROVING   |
| Mean Risk Score                 | 48.0        | 42.5        | -5.5        | IMPROVING   |
| Active Threats                  | 30          | 22          | -8 (-26.7%) | IMPROVING   |
| Blocked %                       | 55%         | 60%         | +5pp        | IMPROVING   |
| **Composite Score**             | **45 (F)**  | **52 (F)**  | **+7**      | IMPROVING   |

### Direction Legend
- IMPROVING: Metric moved in a more secure direction
- DEGRADING: Metric moved in a less secure direction
- STABLE: Change within +/- 5% (not significant)
- GROWING: Neutral metric that increased (e.g., total API count)

### Trend Summary
Overall posture improved by 7 points (45 -> 52). The largest contributors:
- Critical vulnerabilities reduced by 33% (-6)
- Shadow API percentage dropped 5.7 percentage points
- Threat blocking rate improved from 55% to 60%

Area needing attention: PII-handling API count grew faster than total API count, suggesting new APIs are being deployed with sensitive data handling without sufficient controls.
```

## Template 3: Multi-Environment Scorecard

```
## API Security Posture Scorecard
### Time Window: [startTime] to [endTime]

| Environment              | APIs | Shadow % | Unauth % | PII %  | Crit Vulns | Vuln Density | Mean Risk | Threats | Score | Grade |
|--------------------------|------|----------|----------|--------|------------|--------------|-----------|---------|-------|-------|
| crapi-demo               | 150  | 30.0%    | 16.7%    | 40.0%  | 12         | 3.1          | 42.5      | 22      | 52    | F     |
| fintech-app              | 320  | 6.3%     | 4.7%     | 46.9%  | 3          | 1.8          | 28.3      | 45      | 74    | C     |
| crapi-k8s                | 85   | 22.4%    | 12.9%    | 35.3%  | 8          | 4.5          | 38.0      | 10      | 58    | F     |
| traceable-sast-poc       | 40   | 5.0%     | 10.0%    | 20.0%  | 1          | 1.2          | 22.0      | 3       | 82    | B     |
| default                  | 200  | 15.0%    | 8.0%     | 55.0%  | 5          | 2.0          | 35.0      | 18      | 68    | D     |

### Ranking (Best to Worst)
1. traceable-sast-poc (B, 82)
2. fintech-app (C, 74)
3. default (D, 68)
4. crapi-k8s (F, 58)
5. crapi-demo (F, 52)
```

See also: [parent SKILL.md](../../SKILL.md)
