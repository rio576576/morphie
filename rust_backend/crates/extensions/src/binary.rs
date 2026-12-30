//! Pure-Rust binary encoding/decoding helpers (no JavaScript runtime).

use crate::host::decode_go_utf8;
use base64::{
    Engine, alphabet,
    engine::general_purpose::{GeneralPurpose, GeneralPurposeConfig, STANDARD},
};

#[allow(dead_code)]
pub(crate) fn decode_string(value: &str, encoding: &str) -> Result<Vec<u8>, String> {
    match encoding.trim().to_lowercase().as_str() {
        "" | "utf8" | "utf-8" | "text" => Ok(value.as_bytes().to_vec()),
        "base64" => {
            decode_base64(value.trim()).map_err(|error| format!("invalid base64 data: {error}"))
        }
        "hex" => {
            let value = value.trim().as_bytes();
            let mut bytes = Vec::with_capacity(value.len() / 2);
            let digit = |byte: u8| {
                (byte as char)
                    .to_digit(16)
                    .map(|value| value as u8)
                    .ok_or_else(|| format!("invalid hex data: invalid byte 0x{byte:02x}"))
            };
            for pair in value.chunks(2) {
                let first = digit(pair[0])?;
                if pair.len() < 2 {
                    return Err("invalid hex data: encoding/hex: odd length hex string".into());
                }
                bytes.push(first * 16 + digit(pair[1])?);
            }
            Ok(bytes)
        }
        _ => Err(format!("unsupported byte encoding: {encoding}")),
    }
}

pub(crate) fn decode_base64(value: &str) -> Result<Vec<u8>, base64::DecodeError> {
    let engine = GeneralPurpose::new(
        &alphabet::STANDARD,
        GeneralPurposeConfig::new().with_decode_allow_trailing_bits(true),
    );
    if value.contains(['\r', '\n']) {
        engine.decode(value.replace(['\r', '\n'], ""))
    } else {
        engine.decode(value)
    }
}

pub(crate) fn encode(bytes: &[u8], encoding: &str) -> Result<String, String> {
    match encoding.trim().to_lowercase().as_str() {
        "" | "base64" => Ok(STANDARD.encode(bytes)),
        "hex" => Ok(morphie_core::lower_hex(bytes)),
        "utf8" | "utf-8" | "text" => Ok(decode_go_utf8(bytes)),
        _ => Err(format!("unsupported byte encoding: {encoding}")),
    }
}
