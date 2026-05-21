/// Open/demo mode: instant membership when open_membership == 1.
/// Entry point for users to join without request/approve flow.
module villages_finance::members_open {

use std::signer;
use std::option;
use villages_finance::members;
use villages_finance::parameters;

/// Instant join when open_membership == 1. Role must be Depositor (2) or Validator (3).
public entry fun request_membership_instant(
    applicant: &signer,
    registry_addr: address,
    role: u8,
    parameter_registry_addr: address,
) {
    let open = parameters::get_parameter(b"open_membership", parameter_registry_addr);
    assert!(option::is_some(&open) && *option::borrow(&open) == 1, 1); // E_NOT_AUTHORIZED
    members::add_member_instant(applicant, registry_addr, role);
}

}
