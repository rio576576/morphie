//! UTF-8 decoding helpers compatible with the backend's byte-by-byte invalid
//! sequence replacement rules.

pub(crate) fn decode_go_utf8_owned(bytes: Vec<u8>) -> String {
    match String::from_utf8(bytes) {
        Ok(text) => text,
        Err(error) => decode_go_utf8(error.as_bytes()),
    }
}

pub(crate) fn decode_go_utf8(mut bytes: &[u8]) -> String {
    let mut decoded = String::with_capacity(bytes.len());
    while !bytes.is_empty() {
        match std::str::from_utf8(bytes) {
            Ok(valid) => {
                decoded.push_str(valid);
                break;
            }
            Err(error) => {
                let prefix = error.valid_up_to();
                decoded
                    .push_str(std::str::from_utf8(&bytes[..prefix]).expect("valid UTF-8 prefix"));
                decoded.push('\u{fffd}');
                bytes = &bytes[prefix + 1..];
            }
        }
    }
    decoded
}
