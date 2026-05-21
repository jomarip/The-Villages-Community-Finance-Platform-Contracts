/**
 * Set parameters for open/demo mode so judges and users can experience flows without validators/KYC.
 * Run after initialize. Uses admin capability to set:
 *   compliance_required = 0  (skip whitelist for deposit, invest, time-bank approve)
 *   validator_required = 0   (any member can approve time-bank requests)
 *   open_membership = 1      (instant join for Depositor/Validator roles)
 */
script {
    use villages_finance::parameters;

    entry fun set_demo_parameters(admin: signer, parameter_registry_addr: address) {
        parameters::set_parameter(&admin, b"compliance_required", 0, parameter_registry_addr);
        parameters::set_parameter(&admin, b"validator_required", 0, parameter_registry_addr);
        parameters::set_parameter(&admin, b"open_membership", 1, parameter_registry_addr);
    }
}
