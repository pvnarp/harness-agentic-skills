# Posture Benchmarking - Scoring Methodology and Targets

The composite posture score, sub-score formulas, grade mapping, and recommended target values referenced from the parent [`SKILL.md`](../../SKILL.md).

## Contents

- [Composite Posture Scoring Methodology](#composite-posture-scoring-methodology)
  - [Overview](#overview)
  - [Sub-Score Definitions](#sub-score-definitions)
  - [Composite Score Calculation](#composite-score-calculation)
  - [Letter Grade Mapping](#letter-grade-mapping)
- [Setting Posture Targets](#setting-posture-targets)
  - [Target Definition Format](#target-definition-format)
  - [Recommended Default Targets](#recommended-default-targets)

## Composite Posture Scoring Methodology

### Overview

The composite posture score condenses multiple security metrics into a single 0-100 score. Higher is better. The score answers: "How secure is this environment's API surface?"

### Sub-Score Definitions

Each sub-score runs 0-100. Higher is better (lower risk).

#### 1. Exposure Sub-Score (weight: 25%)

Measures how exposed the API surface is.

```
shadowPenalty    = (shadowAPIs / totalAPIs) * 100
externalPenalty  = (externalAPIs / totalAPIs) * 50    # External is expected; less penalty
unauthPenalty    = (unauthAPIs / totalAPIs) * 100

exposureScore = 100 - min(100, shadowPenalty + externalPenalty + unauthPenalty)
```

Rationale: Shadow APIs are fully penalized because they represent unknown risk. External APIs are partially penalized because some external exposure is normal. Unauthenticated APIs are fully penalized.

#### 2. Data Risk Sub-Score (weight: 15%)

Measures sensitive data exposure.

```
piiRatio = piiAPIs / totalAPIs

if piiRatio <= 0.10: dataRiskScore = 100
if piiRatio <= 0.25: dataRiskScore = 80
if piiRatio <= 0.50: dataRiskScore = 60
if piiRatio <= 0.75: dataRiskScore = 40
if piiRatio > 0.75:  dataRiskScore = 20
```

Rationale: Some PII-handling APIs are normal. The concern is when a large proportion of the surface handles sensitive data, increasing blast radius.

#### 3. Vulnerability Sub-Score (weight: 30%)

The most heavily weighted category. Based on vulnerability density.

```
vulnDensity = ((critical * 10) + (high * 5) + (medium * 2) + (low * 1)) / totalAPIs

if vulnDensity == 0:    vulnScore = 100
if vulnDensity <= 1:    vulnScore = 90
if vulnDensity <= 5:    vulnScore = 70
if vulnDensity <= 15:   vulnScore = 50
if vulnDensity <= 30:   vulnScore = 30
if vulnDensity > 30:    vulnScore = 10
```

Rationale: Vulnerability density normalizes across environments of different sizes. The weighted formula prioritizes critical/high findings.

#### 4. Risk Score Sub-Score (weight: 15%)

Based on the platform's own API risk scores.

```
meanRisk = average(apiRiskScore for all APIs with non-null scores)

riskSubScore = max(0, 100 - meanRisk)
```

Rationale: Directly inverts the platform's risk score. A mean risk of 20 yields a sub-score of 80.

#### 5. Threat Activity Sub-Score (weight: 10%)

Measures active threat pressure.

```
threatDensity = activeThreatCount / totalAPIs

if threatDensity == 0:    threatScore = 100
if threatDensity <= 0.1:  threatScore = 80
if threatDensity <= 0.5:  threatScore = 60
if threatDensity <= 1.0:  threatScore = 40
if threatDensity > 1.0:   threatScore = 20

# Bonus: increase score by 10 (capped at 100) if blocked% > 80%
if blockedPercentage > 0.80: threatScore = min(100, threatScore + 10)
```

Rationale: Some threat activity is normal in production. The score degrades with density and rewards high block rates.

#### 6. API Hygiene Sub-Score (weight: 5%)

Measures API management maturity indicators.

```
learntRatio  = learntAPIs / totalAPIs       # APIs with behavioral models
scoredRatio  = riskScoredAPIs / totalAPIs    # APIs with risk scores

hygieneScore = (learntRatio * 50) + (scoredRatio * 50)
```

Rationale: Higher coverage of learnt APIs and risk-scored APIs indicates better observability and management.

### Composite Score Calculation

```
compositeScore = (exposureScore * 0.25)
               + (dataRiskScore * 0.15)
               + (vulnScore * 0.30)
               + (riskSubScore * 0.15)
               + (threatScore * 0.10)
               + (hygieneScore * 0.05)
```

### Letter Grade Mapping

| Score Range | Grade | Interpretation |
|---|---|---|
| 90-100 | A | Excellent posture. Minimal exposure, few vulnerabilities, low threat activity. |
| 80-89 | B | Good posture. Some areas need attention but no critical gaps. |
| 70-79 | C | Adequate posture. Notable gaps exist that should be addressed. |
| 60-69 | D | Below average. Significant exposure or vulnerability issues. |
| 0-59 | F | Poor posture. Immediate remediation needed across multiple areas. |

## Setting Posture Targets

When the user asks to set or evaluate targets, use this framework.

### Target Definition Format

```
## Posture Targets for [Environment]
### Target Date: [date]

| Metric                 | Current | Target  | Gap     | Priority |
|------------------------|---------|---------|---------|----------|
| Shadow API %           | 30.0%   | < 10%   | -20pp   | HIGH     |
| Unauthenticated API %  | 16.7%   | < 5%    | -11.7pp | HIGH     |
| Critical Vulns         | 12      | 0       | -12     | CRITICAL |
| High Vulns             | 28      | < 10    | -18     | HIGH     |
| Vuln Density           | 3.1     | < 2.0   | -1.1    | MEDIUM   |
| Mean Risk Score        | 42.5    | < 30    | -12.5   | MEDIUM   |
| Blocked %              | 60%     | > 90%   | +30pp   | MEDIUM   |
| Composite Score        | 52 (F)  | > 75 (C)| +23     | -        |
```

### Recommended Default Targets

| Metric | Good Target | Stretch Target |
|---|---|---|
| Shadow API % | < 10% | < 5% |
| Unauthenticated API % | < 5% | < 2% |
| PII API % | context-dependent | context-dependent |
| Critical Vulns | 0 | 0 |
| High Vulns | < 10 | 0 |
| Vuln Density | < 2.0 | < 1.0 |
| Mean Risk Score | < 30 | < 20 |
| Blocked % | > 80% | > 95% |
| Composite Score | > 75 (C) | > 90 (A) |

See also: [parent SKILL.md](../../SKILL.md)
