script {
    use std::signer;
    use std::string;
    use villages_finance::members;
    use villages_finance::compliance;
    use villages_finance::admin;
    use villages_finance::timebank;
    use villages_finance::investment_pool;
    use villages_finance::project_registry;
    use villages_finance::parameters;
    use villages_finance::treasury;
    use villages_finance::governance;
    use villages_finance::time_token;
    use villages_finance::token;
    use villages_finance::rewards;
    use villages_finance::fractional_asset;
    use villages_finance::registry_hub;
    
    fun initialize(admin: signer) {
        let admin_addr = signer::address_of(&admin);
        
        // Initialize basic modules (no parameters needed)
        admin::initialize(&admin);
        members::initialize(&admin);
        compliance::initialize(&admin);
        timebank::initialize(&admin);
        investment_pool::initialize(&admin);
        project_registry::initialize(&admin);
        parameters::initialize(&admin);
        fractional_asset::initialize(&admin);
        registry_hub::initialize(&admin);
        
        // Initialize token (community token) - needed for governance and rewards
        // Using sensible defaults for testing
        let _token_metadata = token::initialize(
            &admin,
            string::utf8(b"Villages Community Token"),
            string::utf8(b"VCT"),
            8, // standard decimals
            string::utf8(b"Community governance and rewards token"),
            string::utf8(b""), // no icon_uri
        );
        
        // Initialize time_token (now uses 8 decimals, name="timeDollar", symbol="time")
        let _time_token_metadata = time_token::initialize(&admin);
        
        // Initialize treasury with specified parameters
        treasury::initialize(
            &admin,
            b"Genesis", // name
            b"gen",     // symbol
            8,          // decimals (standard)
            b"genesis treasury", // description
        );
        
        // Initialize governance with test parameters
        // Using admin_addr for both registries since all point to contract address
        governance::initialize(
            &admin,
            admin_addr, // members_registry_addr
            admin_addr, // token_admin_addr
        );
        
        // Initialize rewards with test parameters
        // Using pool_id=0, minimum_threshold=0 for testing
        rewards::initialize(
            &admin,
            0,          // pool_id
            0,          // minimum_threshold
            admin_addr, // pool_address
            admin_addr, // token_admin_addr
        );
    }
}
