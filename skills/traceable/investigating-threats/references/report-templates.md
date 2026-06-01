# Threat Investigation - Report Templates

Output formatting templates referenced by [`SKILL.md`](../../SKILL.md). Use these as starting points when summarizing investigation results for end users.

## Landscape Overview Template

```
## Threat Landscape Summary

**Total active threats**: <N>
**Environment**: <env or "all">

### By Severity
| Severity | Count | % of Total |
|----------|-------|------------|
| CRITICAL | ...   | ...        |
| HIGH     | ...   | ...        |

### By Type
| Threat Type        | Count | Top Targeted API         |
|--------------------|-------|--------------------------|
| SQL Injection      | ...   | ...                      |

### Blocking Effectiveness
- Blocked: <N> (<percentage>)
- Unblocked: <N> (<percentage>)
```

## Actor Profile Template

```
## Actor Profile: <actorId>

| Field              | Value                  |
|--------------------|------------------------|
| Actor ID           | <actorId>              |
| Status             | <status>               |
| Score              | <score> (<category>)   |
| Country            | <country>              |
| IP Reputation      | <reputation>           |

### Activity Summary
| Type | Behavior | Target API | Severity | Events | Blocked | First Seen | Last Seen |
|------|----------|------------|----------|--------|---------|------------|-----------|
```

See also: [parent SKILL.md](../../SKILL.md)
