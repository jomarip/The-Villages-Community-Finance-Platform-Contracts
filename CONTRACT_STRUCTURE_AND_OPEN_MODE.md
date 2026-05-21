# Villages Finance Move Contract: Structure, Validation & Open/Demo Mode

Structured summary of the `villages_finance` Move codebase: parameters, validation touchpoints, creation flows, and changes needed for an "open/demo" mode.

---

## 1. Configurable Parameters

### parameters.move
- **ParameterRegistry**: key-value store `OrderedMap<vector<u8>, u64>` at a registry address (typically admin).
- **No predefined parameter names** in code. Parameters are arbitrary `(name, value)` pairs set by admin or updated via governance.
- **Ways to set/change**:
  - `set_parameter(admin, parameter_name, value, registry_addr)` — admin only.
  - `update_parameter_via_governance(executor, proposal_id, parameter_name, new_value, gov_addr, registry_addr)` — requires proposal status = Executed (3).
- **Change history** is kept in `ParameterRegistry.change_history` (parameter_name, old/new value, changed_by, proposal_id, timestamp).

### Hardcoded / implicit limits (not in ParameterRegistry)
- **compliance.move**: batch size ≤ 100 for `bulk_whitelist_addresses` / `bulk_remove_from_whitelist`.
- **members.move**: batch size ≤ 100 for `bulk_register_members` / `bulk_update_roles`; address/roles vectors must match length.
- **admin.move**: `update_interest_rate` — rate ≤ 10000 (basis points).

---

## 2. Compliance / Validation / Validator Logic

### compliance.move
- **ComplianceRegistry**: whitelist `OrderedMap<address, bool>` stored at an address (often admin).
- **Enforcement**: Admin-only write; no automatic KYC — whitelist is updated after off-chain verification.
- **Entry points**: `whitelist_address`, `remove_from_whitelist`, `bulk_whitelist_addresses`, `bulk_remove_from_whitelist` — all require `admin::has_admin_capability(admin_addr)`.
- **Views**: `is_whitelisted(addr, registry_addr)`, `list_whitelisted_addresses`, `get_whitelist_count`, `exists_compliance_registry`.

### Where whitelist is enforced (user-blocking)
| Module           | Entry / flow                    | Check |
|-----------------|----------------------------------|-------|
| **treasury**    | `deposit`                        | `compliance::is_whitelisted(depositor_addr, compliance_registry_addr)` |
| **timebank**    | `approve_request` (before mint) | `compliance::is_whitelisted(request.requester, compliance_registry_addr)` |
| **investment_pool** | `invest`                     | `compliance::is_whitelisted(investor_addr, pool.compliance_registry_addr)` |
| **time_token**  | `transfer` (if transfer_restricted) | Sender and recipient must be whitelisted |

### admin.move
- **AdminCapability**: resource at admin address; required for admin-only actions.
- **ModulePause**: `OrderedMap<module_name, bool>` — pause/unpause by module name.
- **Important**: `is_module_paused(module_name, admin_addr)` exists but **is not called** in treasury, timebank, investment_pool, etc. Pause is available for governance/emergency but not yet enforced at entry points.

### registry_config.move
- Validation helpers only (no state): `validate_members_registry`, `validate_compliance_registry`, `validate_governance`. Used by parameters, project_registry, etc., to assert registry addresses are valid.

---

## 3. Entry Points for Community / Registry Creation and Gates

### RegistryHub (registry_hub.move)
- **initialize(admin)**: Creates `RegistryHub` at `admin` address. No gate; anyone can initialize a hub at their own address.
- **register_community(admin, hub_addr, community_id, members_registry_addr, compliance_registry_addr, treasury_addr, pool_registry_addr, fractional_shares_addr, governance_addr, token_admin_addr, time_token_admin_addr)**  
  - **Gate**: `hub.admin == signer::address_of(admin)` (caller must be hub owner).  
  - **Validation**: Hub must exist; `community_id` must not already exist. No validation that the passed addresses actually host the right resources (e.g. that `compliance_registry_addr` has a ComplianceRegistry).

Community “creation” in this codebase is **registration of a pre-existing set of registries** under a hub. The actual creation of those registries (members, compliance, treasury, governance, etc.) is done elsewhere (e.g. deployer/scripts).

### Per-registry initialization (who can create)
- **members**: `initialize(admin)` — creates `MembershipRegistry` and `MembershipRequestRegistry` at admin; registers admin as first member (role Admin). No cap check; first deployer sets admin.
- **compliance**: `initialize(admin)` — creates `ComplianceRegistry` at admin. No cap check.
- **admin**: `initialize(admin)` — creates `AdminCapability` and `ModulePause` at admin. No cap check.
- **parameters**: `initialize(admin)` — creates `ParameterRegistry` at admin. No cap check.
- **project_registry**: `initialize(admin)` — idempotent; creates `ProjectRegistry` at admin. No cap check.
- **governance**: `initialize(admin, members_registry_addr, token_admin_addr)` — creates `Governance` at admin. No cap check.
- **treasury**: `initialize(admin, name, symbol, decimals, description)` — creates treasury + FA at admin. No cap check.
- **timebank**: `initialize(admin)` — idempotent; creates `TimeBank` at admin. No cap check.
- **time_token**: initialized once (e.g. by deployer). **Mint**: `mint(validator, to, hours, time_token_admin_addr)` — requires `admin::has_admin_capability(validator)` (admin only in practice).
- **registry_hub**: `initialize(admin)` — creates hub at admin. No cap check.

So: **community/registry creation is gated only by “who deploys and calls initialize”** (typically deployer). The only creation-time “gate” in contract logic is **RegistryHub.register_community** (hub owner only).

---

## 4. Checkpoints / Approval Flows That Block User Journeys

| Journey / action              | Blocking checkpoint |
|------------------------------|----------------------|
| **Deposit to treasury**      | Must be **member** and **whitelisted**. |
| **Invest in pool**           | Must be **member** and **whitelisted**. |
| **Receive time tokens**      | User submits `create_request`; **validator or admin** must call `approve_request`; on approve, **whitelist** is checked — only then are time tokens minted. |
| **Propose project**          | Must be **member** (`project_registry::propose_project`). |
| **Project goes live**        | **Admin** must call `approve_project` (then admin can `update_status` to Active, etc.). |
| **Create governance proposal** | Must be **member**. |
| **Proposal voting**          | Proposal must be **activated** by **admin** (`activate_proposal`); only then can members vote. |
| **Proposal execution**       | **Admin** calls `finalize_proposal` (pass/reject); then **admin** calls `execute_proposal`. |
| **Membership**               | User calls `request_membership`; **admin or validator** must call `approve_membership` (or reject). Until then, user cannot be member and is blocked from member-only flows. |
| **Time token transfers**     | If `enable_transfer_restrictions` is set, both sender and recipient must be **whitelisted**. |

Summary of “approvers”:
- **Admin (AdminCapability)**: whitelist, membership (direct register/bulk), project approve/status, governance activate/finalize/execute, treasury withdraw-to-pool, time_token mint, investment_pool admin flows, rewards admin.
- **Validator (role)**: membership approve/reject, timebank approve/reject requests (and thus time token minting).

---

## 5. Structure of registry_hub, project_registry, members, governance

### registry_hub
- **RegistryHub**: `admin: address`, `communities: OrderedMap<u64, CommunityConfig>`.
- **CommunityConfig** (per community_id):  
  `members_registry_addr`, `compliance_registry_addr`, `treasury_addr`, `pool_registry_addr`, `fractional_shares_addr`, `governance_addr`, `token_admin_addr`, `time_token_admin_addr`.
- No compliance or membership checks inside the hub; it is a pure mapping from `(hub_addr, community_id)` to config. Access control is “hub owner can register/update.”

### project_registry
- **ProjectRegistry**: `projects: BigOrderedMap<u64, Project>`, `project_counter`. Stored at a registry address (e.g. admin).
- **Project**: proposer, metadata_cid, target_usdc, target_hours, is_grant, status (Proposed / Approved / Active / Completed / Cancelled), created_at.
- **propose_project**: requires valid `ProjectRegistry` and `Members` registry; proposer must be member. No whitelist.
- **approve_project** / **update_status**: admin only.

### members
- **MembershipRegistry**: `registry: OrderedMap<address, Role>`, `counter`. Stored at registry address (e.g. admin).
- **MembershipRequestRegistry**: `requests`, `address_to_request`, `counter` — for pending membership requests.
- **Member** (per-user resource): `role` (Admin=0, Borrower=1, Depositor=2, Validator=3).
- **register_member** / **bulk_register_members**: admin only.
- **request_membership** → **approve_membership** / **reject_membership**: approver = admin or validator. No whitelist check for requesting or approving membership.

### governance
- **Governance**: `proposals: OrderedMap<u64, GovernanceProposal>`, `proposal_counter`, optional resource account signer/address. Stored at gov address (e.g. admin).
- **GovernanceProposal**: proposer, title, description, status (Pending / Active / Passed / Rejected / Executed), votes_yes/no/abstain, voters, voter_power, threshold, voting_mechanism, action, members_registry_addr, token_admin_addr.
- **create_proposal**: member only.
- **activate_proposal**: admin only.
- **vote**: member only; proposal must be Active.
- **finalize_proposal**: admin only (sets Passed/Rejected).
- **execute_proposal**: admin only (executes action, sets Executed).

---

## 6. What Would Need to Be Added for “Open/Demo” Mode

To support an open or demo mode where users are not blocked by compliance or approval gates:

### Option A: Parameter-driven bypass (recommended if no contract upgrade)
1. **Parameter**: Add a well-known parameter (e.g. `b"open_mode"` or `b"compliance_bypass"`) in `ParameterRegistry` (e.g. 0 = closed, 1 = open).
2. **Treasury deposit**: In `deposit`, if `parameters::get_parameter(b"open_mode", registry_addr) == option::some(1)`, skip `compliance::is_whitelisted` (and optionally relax membership if desired). Same idea for **investment_pool::invest** and **timebank::approve_request** (or treat “open” as pre-approve for requests).
3. **Time token transfer**: When transfer_restricted is true, either skip whitelist when open_mode is set or disable transfer restrictions in demo (already possible via `disable_transfer_restrictions`).
4. **Membership**: For demo, either:
   - Auto-approve: add a path where `approve_membership` is called automatically when open_mode is set, or
   - Allow “open” membership: e.g. a new entry that adds the caller as a member with a default role if open_mode == 1 (would require a new entry in members.move that does not require admin/validator).
5. **Projects**: Optionally auto-approve projects when open_mode is set (e.g. in `propose_project` set status to Approved, or add an entry that admin can use to batch-approve). Or keep project approval as-is for demo.
6. **Governance**: Optionally auto-activate proposals when open_mode is set (or leave as-is for demo).

### Option B: Separate “demo” compliance registry
- Deploy a second ComplianceRegistry and whitelist all demo addresses (or a wildcard is not possible in current design). Then point the community’s `compliance_registry_addr` to this registry. No code change, but whitelist management remains.

### Option C: New entry points / modules
- Add `register_member_open(applicant, registry_addr, role)` in members (no approval), gated by a parameter or by a dedicated “demo” role. Add `deposit_open`, `invest_open` that skip whitelist when a global or per-community “open_mode” flag is set. This requires more code and testing.

### Implementation checklist for Open/Demo (minimal)
- [ ] Introduce a single well-known parameter (e.g. `open_mode: u64`) and set it via `set_parameter` for the demo community.
- [ ] In **treasury::deposit**: if open_mode == 1, skip `compliance::is_whitelisted` (and optionally membership check if you want fully open deposits).
- [ ] In **investment_pool::invest**: same bypass when open_mode == 1.
- [ ] In **timebank::approve_request**: either skip whitelist when open_mode == 1 or add an auto-approve path for requests when open (e.g. validator bypass or time-based auto-approve).
- [ ] In **members**: either auto-approve pending requests when open_mode == 1 (cron or script) or add `request_membership_instant(applicant, registry_addr, role)` that adds member when open_mode == 1 (and optionally only for role Depositor/Validator to limit abuse).
- [ ] In **time_token**: if using transfer restrictions, either set open_mode and skip whitelist in transfer, or call `disable_transfer_restrictions` for demo.
- [ ] Optionally enforce **module pause** at entry points (e.g. treasury, timebank, investment_pool) so that in production, pause actually blocks usage: at top of each entry, if `admin::is_module_paused(b"treasury", admin_addr)` then abort. This is independent of open/demo but improves safety.

---

## Quick reference: Validation touchpoints

| Location              | Check type        | Condition |
|-----------------------|-------------------|-----------|
| compliance (all writes) | Admin            | has_admin_capability |
| parameters::set_parameter | Admin         | has_admin_capability |
| parameters::update_parameter_via_governance | Governance | proposal executed |
| registry_hub::register_community | Hub owner   | hub.admin == signer |
| members::register_member / bulk_* | Admin     | has_admin_capability |
| members::approve_membership / reject | Admin or Validator | role |
| project_registry::propose_project | Member   | is_member_with_registry |
| project_registry::approve_project / update_status | Admin | has_admin_capability |
| governance::create_proposal | Member     | is_member_with_registry |
| governance::activate_proposal / finalize / execute | Admin | has_admin_capability |
| treasury::deposit     | Member + Whitelist | is_member + is_whitelisted |
| timebank::approve_request | Validator/Admin + Whitelist | role + is_whitelisted(requester) |
| investment_pool::invest | Member + Whitelist | is_member + is_whitelisted |
| time_token::transfer  | Optional whitelist | If transfer_restricted: sender & recipient whitelisted |
