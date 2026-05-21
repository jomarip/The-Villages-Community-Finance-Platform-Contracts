# Validated vs Open/Demo Community

## Parameter checklist

| Parameter | Validated (default) | Open/Demo |
|-----------|----------------------|-----------|
| `compliance_required` | 1 (or unset) | 0 |
| `validator_required` | 1 (or unset) | 0 |
| `open_membership` | 0 (or unset) | 1 |

## Launch order

### Validated community
1. Deploy and run `initialize`.
2. Register community via `register_community` (include `parameter_registry_addr`).
3. Leave parameters unset or set `compliance_required=1`, `validator_required=1`, `open_membership=0`.
4. Whitelist members (KYC) and assign validators; members request membership and wait for approval.

### Open/Demo community
1. Deploy and run `initialize`.
2. Run `set_demo_parameters(admin, parameter_registry_addr)` so `compliance_required=0`, `validator_required=0`, `open_membership=1`.
3. Register community via `register_community` (same `parameter_registry_addr`).
4. Users can instant-join (Depositor/Validator), deposit without whitelist, and any member can approve time-bank requests.

See `PARAMETERS.md` for parameter semantics and `scripts/set_demo_parameters.move` for the script.
