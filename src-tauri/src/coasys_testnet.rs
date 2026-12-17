//! This internal fork only installs the existing Coasys test network.
//! No secret material: these are the public identity pins supplied by its operator.
pub const NETWORK_SEED: &str = "coasys-dev-hf-1";
pub const PROGENITOR: &str = "uhCAkRaI6Ncw-eT3g2egvADdzC2DYELcuJmdKN2nIqgR_MVVPXFib";
pub const SIGNER: &str = "uhCAkNQsJqZDDNbrMkH9iCWDzLIwvK541Oxd1h1tBvoMcGLO4afgy";

pub fn validate(
    seed: &str,
    progenitor: Option<&str>,
    signer: Option<&str>,
    property_count: usize,
    has_proof: bool,
) -> Result<(), String> {
    if seed != NETWORK_SEED
        || progenitor != Some(PROGENITOR)
        || signer != Some(SIGNER)
        || property_count != 2
        || !has_proof
    {
        return Err("This internal build only joins the signed Coasys test network; use its unmodified provision, not Create Network.".into());
    }
    Ok(())
}

/// Preserve AD4M's MessagePack property map order; JSON maps alone lose it.
pub fn canonical_properties(props: &serde_json::Value) -> Option<yaml_serde::Value> {
    let mut yaml_val = yaml_serde::to_value(&props).ok()?;
    // AD4M's 1.0.1 manifest serializes these keys in THIS order. MessagePack
    // map order changes the DNA hash even though JSON object order does not.
    if let yaml_serde::Value::Mapping(map) = &mut yaml_val {
        let mut ordered = yaml_serde::Mapping::new();
        for name in ["progenitor_pubkey", "joining_server_signer"] {
            let key = yaml_serde::Value::String(name.to_string());
            if let Some(value) = map.remove(&key) {
                ordered.insert(key, value);
            }
        }
        ordered.extend(std::mem::take(map));
        *map = ordered;
    }
    Some(yaml_val)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn property_serialization_matches_ad4m_not_alphabetical_json() {
        let properties = canonical_properties(&serde_json::json!({
            "joining_server_signer": SIGNER,
            "progenitor_pubkey": PROGENITOR,
        }))
        .unwrap();
        let expected: yaml_serde::Value = serde_json::from_str(&format!(
            "{{\"progenitor_pubkey\":\"{}\",\"joining_server_signer\":\"{}\"}}",
            PROGENITOR, SIGNER,
        ))
        .unwrap();
        assert_eq!(
            rmp_serde::to_vec_named(&properties).unwrap(),
            rmp_serde::to_vec_named(&expected).unwrap()
        );
        let actual: Vec<_> = properties
            .as_mapping()
            .unwrap()
            .keys()
            .map(|k| k.as_str().unwrap())
            .collect();
        assert_eq!(actual, ["progenitor_pubkey", "joining_server_signer"]);
    }

    #[test]
    fn accepts_only_the_pinned_network_with_a_proof() {
        assert!(validate(NETWORK_SEED, Some(PROGENITOR), Some(SIGNER), 2, true).is_ok());
        assert!(validate("other", Some(PROGENITOR), Some(SIGNER), 2, true).is_err());
        assert!(validate(NETWORK_SEED, Some("other"), Some(SIGNER), 2, true).is_err());
        assert!(validate(NETWORK_SEED, Some(PROGENITOR), Some("other"), 2, true).is_err());
        assert!(validate(NETWORK_SEED, Some(PROGENITOR), Some(SIGNER), 3, true).is_err());
        assert!(validate(NETWORK_SEED, Some(PROGENITOR), Some(SIGNER), 2, false).is_err());
        assert!(validate(NETWORK_SEED, None, None, 0, true).is_err());
    }
}
