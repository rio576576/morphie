//! Backend services for Morphie. Dynamic JavaScript extension execution and
//! registry fetching have been removed; this crate preserves core host,
//! logging, lyrics, library, metadata, and FFmpeg services.

pub mod auth;
pub mod backend;
mod binary;
pub mod crypto;
mod download;
pub mod environment;
pub mod ffmpeg;
pub mod files;
mod host;
pub mod logging;
pub mod lyrics;
pub mod manager;
pub mod manifest;
pub mod package;
mod provider;
mod redact;
pub mod repository;
mod resolution;
mod runtime;
pub mod signed_session;
pub mod storage;
pub mod transfer_policy;
mod utility_host;
// Pure path checks, so host tests cover them on every platform.
#[cfg(any(not(unix), test))]
mod windows_path;

pub use runtime::{ExtensionError, ExtensionRuntime, ExtensionServices, RuntimeLimits};
