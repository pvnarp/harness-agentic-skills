# Traceable attribute cheatsheet

Common attribute keys per scope, pulled live from `traceable-ai:get_attribute_mappings`. Use this as a fast reference when authoring `entities` / `explore` / `threatActivities` queries. **`traceable-ai:get_attribute_mappings(scope)` is still the source of truth**  -  call it when you need the full list (this doc covers the most-used 90%, not every attribute).

## Contents

- [Scopes](#scopes)
- [API scope (most common)](#api-scope-most-common)
  - [Identity & ownership](#identity-ownership)
  - [Discovery state](#discovery-state)
  - [Security posture](#security-posture)
  - [Sensitive data](#sensitive-data)
  - [AI / GenAI](#ai-genai)
  - [Traffic / errors](#traffic-errors)
  - [Schema / spec](#schema-spec)
  - [Scanning](#scanning)
  - [Default filter set for canonical API inventory queries](#default-filter-set-for-canonical-api-inventory-queries)
- [SERVICE scope](#service-scope)
- [DOMAIN scope](#domain-scope)
- [DOMAIN_EVENT scope (used by `explore`)](#domainevent-scope-used-by-explore)
  - [Identity / classification](#identity-classification)
  - [Severity / confidence](#severity-confidence)
  - [Network / IP](#network-ip)
  - [Actor (threat agent)](#actor-threat-agent)
  - [Endpoint context](#endpoint-context)
  - [Sensitive data](#sensitive-data)
  - [Anomaly](#anomaly)
  - [Span](#span)
  - [Other](#other)
- [ACTOR scope](#actor-scope)
- [Filter operator quick reference](#filter-operator-quick-reference)
- [See also](#see-also)

## Scopes

`traceable-ai:get_attribute_mappings` accepts these scopes:

- **Entity scopes:** `API`, `SERVICE`, `DOMAIN`, `BACKEND`, `ACTOR`, `BACKEND_API`
- **Explore scopes:** `DOMAIN_EVENT`, `PROTECTION_SPAN`

The `entities` query uses entity scopes. The `explore` query uses explore scopes. The `threatActivities` query has its own attribute pattern (see `query-template-catalog.md`).

## API scope (most common)

The richest attribute set. Used by `/inventorying-apis`, `/assessing-risk`, `/discovering-shadow-apis`, `/analyzing-auth-coverage`, `/analyzing-pii-exposure`, `/mapping-attack-surface`, `/engineering-deep-dive`.

### Identity & ownership
| Key | Type | Description |
|-----|------|-------------|
| `id` | string | API ID |
| `name` | string | API name |
| `serviceId` / `serviceName` | string | Owning service |
| `domainIds` / `domainNames` | string[] | Hosting domains |
| `owner` | string | API owner |
| `labels` | string[] | User-applied labels |
| `applicationGroupIds` | string[] | Application group memberships (resolve names via `traceable-ai:lookup_entity_details`) |
| `environment` | string | Deployment environment |

### Discovery state
| Key | Type | Description |
|-----|------|-------------|
| `apiDiscoveryState` | string | `UNDER_DISCOVERY` / `DISCOVERED` / `MERGED` / `UNDER_INVESTIGATION` |
| `apiDiscoveryFrom` | string | Source of discovery |
| `discoverySources` | string[] | All discovery sources |
| `isLearnt` | bool | Has the API been learned (filter on `true` for the canonical inventory) |
| `isShadow` | bool | Undocumented / zombie indicator |
| `createdTime` | timestamp | When the API was first discovered |
| `lastCalledTime` / `lastCalledMillis` | timestamp / int64 | Last traffic timestamp |
| `changeLabel` / `changeLabelTimestamp` | string / int64 | `CHANGED` if modified in the time range |

### Security posture
| Key | Type | Description |
|-----|------|-------------|
| `isAuthenticated` | bool | Has authentication |
| `authTypes` | string[] | Auth mechanisms (e.g. `OAuth`, `Bearer`, `Basic`, `mTLS`) |
| `isEncrypted` | bool | TLS / encrypted transport |
| `isExternal` | bool | Internet-facing |
| `securityHeaders` / `securityRequestHeaders` / `securityResponseHeaders` | string[] | Security header inventory |
| `riskScore` | double | Composite API risk |
| `scopedRiskLikelihoodScore` / `scopedRiskImpactScore` | double | Likelihood + impact components |
| `riskScoreCategory` / `scopedRiskLikelihoodScoreCategory` / `scopedRiskImpactScoreCategory` | string | LOW/MEDIUM/HIGH/CRITICAL |
| `scopedApiRiskFactors` | string[] | Specific risk factors |
| `sensitivity` | int64 | Sensitivity score |
| `threatIndex` | string | Live threat index |

### Sensitive data
| Key | Type | Description |
|-----|------|-------------|
| `hasPii` | bool | Carries any sensitive data |
| `piiTypes` / `dataTypeIds` | string[] | Datatypes (resolve IDs via `traceable-ai:get_datatypes_details_from_datatype_ids`) |
| `dataSetIds` | string[] | Compliance dataset IDs (e.g. PCI-DSS, HIPAA, GDPR groupings) |
| `requestPiiTypes` / `requestDataTypeIds` / `requestDataSetIds` | string[] | Request side |
| `responsePiiTypes` / `responseDataTypeIds` / `responseDataSetIds` | string[] | Response side |

### AI / GenAI
| Key | Type | Description |
|-----|------|-------------|
| `isAiAsset` | bool | API is an AI asset |
| `isGenAi` | bool | API is a GenAI endpoint |
| `genAiTypes` | string[] | Vendor (`OpenAI`, `Google`, `Anthropic`, `Cohere`) |
| `genAiModelTypes` | string[] | Model types |

### Traffic / errors
| Key | Type | Description |
|-----|------|-------------|
| `numCalls` | int64 (metric) | Call count - use `metric(expression: {key: "numCalls"}) { sum { value } }` |
| `errorCount` | int64 (metric) | Error count |
| `statusCode` | int64 | Last/most-frequent status code |

### Schema / spec
| Key | Type | Description |
|-----|------|-------------|
| `apiDefinition` | string | OpenAPI definition string |
| `apiType` / `displayApiType` | string | `REST`, `GraphQL`, `gRPC`, etc. |
| `requestBodySchema` / `responseBodySchema` | string | JSON schema |
| `requestHeaders` / `responseHeaders` | string-map | Header inventory |
| `pathParamsSchema` / `queryParamsSchema` | string-map | Path / query param schemas |
| `triePatterns` / `resolvedUrlPatterns` | string-map / string[] | URL matching patterns |

### Scanning
| Key | Type | Description |
|-----|------|-------------|
| `lastScanId` / `lastScanTimestamp` | string / timestamp | Last AST/security testing scan |

### Default filter set for canonical API inventory queries
```
{keyExpression: {key: "isLearnt"}, operator: EQUALS, value: true, type: ATTRIBUTE},
{keyExpression: {key: "apiDiscoveryState"}, operator: IN, value: ["DISCOVERED", "UNDER_DISCOVERY"], type: ATTRIBUTE}
```
Always include `includeInactive: true` on `entities` calls.

## SERVICE scope

| Key | Type | Description |
|-----|------|-------------|
| `id` | string | Service ID |
| `name` | string | Service name |
| `environment` | string | Environment |
| `applicationType` | string | Service type |
| `numCalls` / `errorCount` | int64 (metric) | Traffic metrics |
| `isLearnt` | bool | Service is learned |
| `labels` | string[] | User labels |
| `discoverySources` | string[] | Discovery sources |
| `createdTime` | timestamp | When the service was first observed |

## DOMAIN scope

| Key | Type | Description |
|-----|------|-------------|
| `id` | string | Domain ID |
| `name` | string | Domain name |
| `environment` | string | Environment |
| `isLearnt` | bool | Has been learned |
| `isExternal` | bool | Internet-facing |
| `isIpAddress` | bool | Domain is a raw IP |
| `numCalls` / `errorCount` | int64 (metric) | Traffic metrics |

## DOMAIN_EVENT scope (used by `explore`)

This scope is huge. Top picks for threat / event analysis:

### Identity / classification
| Key | Type | Description |
|-----|------|-------------|
| `id` | string | Event ID |
| `traceId` | string | Trace correlation ID |
| `type` | string | Threat type |
| `name` | string | Rule name |
| `eventDescription` | string | Human-readable description |
| `eventCategory` | string | Threat category |
| `securityEventType` | string | Event family |
| `securityEventTypeId` | string | Type identifier |

### Severity / confidence
| Key | Type | Description |
|-----|------|-------------|
| `securityScoreCategory` | string | `LOW` / `MEDIUM` / `HIGH` / `CRITICAL` |
| `securityScore` | int64 | Numeric score contribution |
| `eventConfidenceLevel` | string | `LOW` / `MEDIUM` / `HIGH` |
| `eventConfidenceScore` | int64 | Numeric confidence |
| `affectedActorScore` | string | Whether this contributed to actor score |
| `eventStatus` | string | `BLOCKED` / `MONITORED` / `TAGGED` / `INTERNAL` / `TESTING` |

### Network / IP
| Key | Type | Description |
|-----|------|-------------|
| `actorIpAddress` | string | Source IP |
| `ipAbuseVelocity` | string | `LOW` / `MEDIUM` / `HIGH` / `CRITICAL` |
| `isIpExternal` | bool | External IP |
| `ipOrganisation` | string | IP org |
| `ipAddressSubnet8` / `ipAddressSubnet16` / `ipAddressSubnet24` | string | CIDR subnets |

### Actor (threat agent)
| Key | Type | Description |
|-----|------|-------------|
| `actorId` | string | Actor name (often an IP) |
| `actorEntityId` | string | Actor entity ID |
| `actorStatus` | string | `NORMAL` / `THREAT_ACTOR` / `RESOLVED` / `ALWAYS_ALLOWED` / `ALWAYS_DENIED` / `SUSPENDED` / `SNOOZED` |
| `actorCountry` / `actorState` / `actorCity` | string | Geolocation |
| `actorDevice` | string | Device fingerprint |
| `actorSession` | string | Session ID |

### Endpoint context
| Key | Type | Description |
|-----|------|-------------|
| `apiId` / `apiName` / `apiUri` | string | Targeted endpoint |
| `serviceId` / `serviceName` | string | Owning service |
| `domainId` / `domainName` | string | Hosting domain |
| `apiIsAuthenticated` / `apiIsEncrypted` | bool | Endpoint posture |
| `apiAuthTypes` | string[] | Endpoint auth |
| `apiRiskScore` / `apiRiskCategory` | double / string | Endpoint risk |
| `apiLabels` | string[] | Endpoint labels |
| `isApiExternal` | bool | Endpoint is external |
| `isGenAiSpan` | bool | AI endpoint span |

### Sensitive data
| Key | Type | Description |
|-----|------|-------------|
| `dataTypeIds` | string[] | Sensitive datatype IDs (use `NOT_EQUALS [\"null\"]` to find events with sensitive data) |
| `dataSetIds` | string[] | API dataset IDs |
| `requestDatasetIds` / `requestDatasetNames` | string[] | Request datasets |
| `responseDatasetIds` / `responseDatasetNames` | string[] | Response datasets |

### Anomaly
| Key | Type | Description |
|-----|------|-------------|
| `anomalousAttribute` | string | The attribute that deviated |
| `anomalousValue` | string | The observed deviating value |

### Span
| Key | Type | Description |
|-----|------|-------------|
| `spanStartTimestamp` | int64 | Event time (millis) |
| `spanId` / `spanType` | string | Span identifiers |
| `requestMethod` / `statusCode` / `statusMessage` | string | HTTP context |
| `userAgent` | string | UA string |
| `endpointType` | string | Endpoint flavor |

### Other
| Key | Type | Description |
|-----|------|-------------|
| `threatLabels` | string-map | Threat labels |
| `threatActivityId` | string | Linked threat activity |
| `fingerprint` | string | Event fingerprint |
| `scannerType` | string | Scanner that detected |
| `environment` | string | Environment |

## ACTOR scope

| Key | Type | Description |
|-----|------|-------------|
| `id` | string | Actor entity UUID |
| `actorId` | string | Username or IP |
| `actorIdType` | string | `ACTOR_ID_TYPE_IP_ADDRESS` / `ACTOR_ID_TYPE_USER_ID` |
| `status` | string | Current actor status (`NORMAL` (Monitored) / `THREAT_ACTOR` / `RESOLVED` / `ALWAYS_ALLOWED` / `ALWAYS_DENIED` / `SUSPENDED` / `SNOOZED`). Use IN/NOT_IN. |
| `lastStatus` | string | Previous status |
| `statusChangeSource` | string | `UI` / `RATE_LIMIT` / `MALICIOUS_SOURCES` / `SYSTEM` / `AUTO_BLOCK` |
| `score` | int64 | Threat score (0-100) |
| `scoreCategory` | string-map | `LOW` / `MEDIUM` / `HIGH` / `CRITICAL`. Always use IN. |
| `lastActivity` | int64 | Last threat event timestamp |
| `lastScoreUpdateTime` / `lastStatusUpdateTime` | int64 | Update timestamps |
| `country` / `city` | string | Last geolocation |
| `device` | string | Last device |
| `ipAddress` / `ipAddresses` | string / string[] | Last + all IPs |
| `hasIpExternal` | bool | Any external IP used |
| `mostSuspiciousIpReputationLevel` | string | `IP_REPUTATION_LEVEL_LOW` / `MEDIUM` / `HIGH` / `CRITICAL` |
| `mostSuspiciousIpCategories` | string[] | `ANONYMOUS_VPN` / `HOSTING_PROVIDER` / `PUBLIC_PROXY` / `TOR_EXIT_NODE` / `BOT` / `SCANNER` |
| `mostSuspiciousIpConnectionType` | string | `RESIDENTIAL` / `MOBILE` / `CORPORATE` / `DATA_CENTER` / `EDUCATION` |
| `mostSuspiciousIpAsn` / `mostSuspiciousIpOrganisation` | string | ASN + org |
| `userAgents` / `suspiciousUserAgents` | string[] | UA history |
| `scanners` / `suspiciousIpAddresses` | string[] | Suspicious lookups |
| `unexpectedResponseCodeEventTypeCount` / `unexpectedUserAgentEventTypeCount` / `eventTypeIdCount` / `filesAccessedCount` | string-map | Behavioral counters |
| `ipTraitsInJson` | string[] | IP trait JSON blobs |

## Filter operator quick reference

| Operator | When to use |
|----------|-------------|
| `EQUALS` / `NOT_EQUALS` | Exact match on a single value |
| `IN` / `NOT_IN` | Match against a list (preferred for enums and string arrays) |
| `LIKE` | Substring match for strings |
| `GREATER_THAN` / `GREATER_THAN_OR_EQUAL_TO` / `LESS_THAN` / `LESS_THAN_OR_EQUAL_TO` | Numeric / timestamp comparison |
| `EXISTS` / `NOT_EXISTS` | Field presence checks |

For boolean attributes, prefer `EQUALS true`/`EQUALS false` over `IN`. For string arrays (like `dataTypeIds`), `EQUALS / NOT_EQUALS` against an empty array is **not supported**  -  use `EXISTS` or `NOT_EQUALS [\"null\"]` to filter for "has any datatype".

## See also

- `query-guide.md`  -  calling sequence, GraphQL syntax rules
- `domain-model.md`  -  entity relationships and broader domain reference
- `query-template-catalog.md`  -  named templates that `traceable-ai:get_graphql_query_template_details` knows
- `compliance-mappings.md`  -  OWASP / SOC 2 / PCI / HIPAA / GDPR mapping
- `traceable-ui-deep-link-patterns.md`  -  `traceable-ai:get_display_urls` shapes
