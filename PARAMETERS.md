# Well-Known Parameters (Open/Demo Mode)

Parameters are stored in `ParameterRegistry` at the community's `parameter_registry_addr` (see `RegistryHub.CommunityConfig`). Values are `u64`. Missing parameter means use the default (validated behavior).

## Parameter Names (bytes in Move)

| Name (vector<u8>) | Meaning | 0 | 1 | Default if missing |
|------------------|---------|---|---|---------------------|
| `b"compliance_required"` | Whether deposit/invest/time-bank require whitelist (KYC) | Skip whitelist (open/demo) | Require whitelist | 1 (require) |
| `b"validator_required"` | Whether only Validator/Admin can approve time-bank requests | Any member can approve | Only Validator or Admin | 1 (validator required) |
| `b"open_membership"` | Whether instant join is allowed (no request/approve) | Request/approve only | Allow instant join (Depositor/Validator roles only) | 0 (request only) |

## Semantics

- **compliance_required = 0**: Open/demo mode for treasury deposit, pool invest, and time-bank approve: whitelist check is skipped. Use for testing and demos; no KYC guarantee.
- **compliance_required = 1** or unset: Validated mode; depositor/investor/requester must be whitelisted.
- **validator_required = 0**: Any member can call `approve_request` for time-bank (in addition to Validator/Admin). Use for demos when no dedicated validator is present.
- **validator_required = 1** or unset: Only Validator or Admin can approve.
- **open_membership = 1**: Callers can use `request_membership_instant` to become a member with role Depositor (2) or Validator (3). Admin (0) and Borrower (1) are not allowed for safety.
- **open_membership = 0** or unset: Only request_membership + approve_membership flow.

## Backward Compatibility

Existing deployments that do not set these parameters get validated behavior (compliance and validator required, no instant join).
