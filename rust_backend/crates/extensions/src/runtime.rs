//! Disabled extension runtime stub. Dynamic JavaScript extension execution
//! (QuickJS) has been removed from Morphie.

use morphie_core::cancellation::{CancellationError, RequestLease};
use std::sync::atomic::AtomicBool;
use std::sync::{Arc, Weak};

#[derive(Clone, Copy, PartialEq, Eq, Default)]
#[allow(dead_code)]
pub(crate) enum LoadMode {
    #[default]
    Initialize,
    Register,
    Validate,
}

#[derive(Default)]
pub(crate) struct Control;

#[allow(dead_code)]
impl Control {
    pub(crate) fn watch_thread(&self) {}

    pub(crate) fn check(&self) -> Result<(), ExtensionError> {
        Err(ExtensionError::Closed)
    }

    pub(crate) fn deadline_remaining(&self) -> std::time::Duration {
        std::time::Duration::ZERO
    }
}

#[derive(Default)]
pub(crate) struct CompiledSource {
    pub(crate) source: Arc<str>,
}

/// Hosts granted by the backend manager. Kept as a structural container for
/// non-JS backend services; no dynamic runtime executes scripts.
#[derive(Clone)]
#[allow(dead_code)]
pub struct ExtensionServices {
    pub legacy_backend: bool,
    pub(crate) lyrics: Weak<morphie_providers::lyrics::LyricsService>,
    pub(crate) lyrics_node: morphie_providers::lyrics::CallNode,
    pub(crate) lyrics_parent: Option<morphie_providers::lyrics::CallNode>,
    pub legacy_files: Option<Arc<crate::files::ExtensionFiles>>,
    pub isrc: Arc<morphie_core::isrc::IndexCache>,
    pub logs: Arc<crate::logging::LogBuffer>,
    pub extension_id: String,
    pub ffmpeg: Arc<crate::ffmpeg::CommandRegistry>,
    pub raw_ffmpeg_stub: bool,
    pub downloads: Arc<morphie_core::downloads::DownloadState>,
    pub storage: Option<Arc<crate::storage::ExtensionStore>>,
    pub files: Option<Arc<crate::files::ExtensionFiles>>,
    pub transfer_policy: crate::transfer_policy::DownloadTransferPolicy,
    pub network: Option<Arc<morphie_network::NetworkSession>>,
    pub auth: Option<Arc<crate::auth::ExtensionAuth>>,
    pub(crate) auth_registry: Option<Arc<crate::auth::AuthRegistry>>,
    pub session: Option<Arc<crate::signed_session::SignedSessionClient>>,
    pub app_version: morphie_core::app_version::AppVersion,
    pub(crate) parent_closed: Option<Arc<AtomicBool>>,
    pub(crate) startup_lease: Option<Arc<RequestLease>>,
    pub(crate) initialize_empty_settings: bool,
    pub(crate) load_mode: LoadMode,
    pub(crate) compiled_source: Option<Arc<CompiledSource>>,
}

impl Default for ExtensionServices {
    fn default() -> Self {
        Self {
            legacy_backend: false,
            lyrics: Weak::new(),
            lyrics_node: morphie_providers::lyrics::CallGraph::default().node(),
            lyrics_parent: None,
            legacy_files: None,
            isrc: Arc::new(morphie_core::isrc::IndexCache::default()),
            logs: Arc::new(crate::logging::LogBuffer::default()),
            extension_id: String::new(),
            ffmpeg: Arc::new(crate::ffmpeg::CommandRegistry::default()),
            raw_ffmpeg_stub: false,
            downloads: Arc::new(morphie_core::downloads::DownloadState::default()),
            storage: None,
            files: None,
            transfer_policy: crate::transfer_policy::DownloadTransferPolicy::default(),
            network: None,
            auth: None,
            auth_registry: None,
            session: None,
            app_version: Default::default(),
            parent_closed: None,
            startup_lease: None,
            initialize_empty_settings: true,
            load_mode: LoadMode::Initialize,
            compiled_source: None,
        }
    }
}

#[derive(Clone, Debug, PartialEq, Eq, thiserror::Error)]
#[allow(dead_code)]
pub enum ExtensionError {
    #[error("extension runtime closed")]
    Closed,
    #[error("extension runtime busy")]
    Busy,
    #[error("execution timeout exceeded")]
    Timeout,
    #[error("{0}")]
    Cancelled(CancellationError),
    #[error("extension did not call registerExtension()")]
    NotRegistered,
    #[error("extension function not found: {0}")]
    MissingFunction(String),
    #[error("invalid extension input: {0}")]
    InvalidInput(String),
    #[error("{0}")]
    Script(String),
}

#[derive(Clone, Debug)]
#[allow(dead_code)]
pub struct RuntimeLimits {
    pub memory_bytes: usize,
    pub stack_bytes: usize,
    pub timeout_ms: u64,
}

impl Default for RuntimeLimits {
    fn default() -> Self {
        Self {
            memory_bytes: 64 * 1024 * 1024,
            stack_bytes: 512 * 1024,
            timeout_ms: 30_000,
        }
    }
}

/// Inert extension runtime. Loading or invoking dynamic extension code always
/// fails with `ExtensionError::Closed`.
#[allow(dead_code)]
pub struct ExtensionRuntime {
    pub(crate) compiled_source: Arc<CompiledSource>,
    downloads: Arc<morphie_core::downloads::DownloadState>,
    network: Option<Arc<morphie_network::NetworkSession>>,
}

#[allow(dead_code)]
impl ExtensionRuntime {
    pub(crate) fn shared_source(&self) -> Arc<str> {
        Arc::clone(&self.compiled_source.source)
    }

    pub fn load(
        _source: &str,
        _settings_json: &str,
        _limits: RuntimeLimits,
    ) -> Result<Self, ExtensionError> {
        Err(ExtensionError::Script(
            "dynamic extensions are disabled".to_owned(),
        ))
    }

    pub fn load_with_services(
        _source: &str,
        _settings_json: &str,
        _limits: RuntimeLimits,
        _services: ExtensionServices,
    ) -> Result<Self, ExtensionError> {
        Err(ExtensionError::Script(
            "dynamic extensions are disabled".to_owned(),
        ))
    }

    pub fn call(
        &self,
        _method: &str,
        _arguments_json: &str,
        _lease: Option<Arc<RequestLease>>,
        _timeout_ms: u64,
    ) -> Result<String, ExtensionError> {
        Err(ExtensionError::Closed)
    }

    pub(crate) fn managed_call(
        &self,
        _method: &str,
        _arguments: &str,
        _action: bool,
        _timeout_ms: u64,
    ) -> Result<String, ExtensionError> {
        Err(ExtensionError::Closed)
    }

    pub(crate) fn managed_call_with_lease(
        &self,
        _method: &str,
        _arguments: &str,
        _action: bool,
        _timeout_ms: u64,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionError> {
        Err(ExtensionError::Closed)
    }

    pub(crate) fn call_provider_operation(
        &self,
        _method: &str,
        _arguments: &str,
        _lease: Option<Arc<RequestLease>>,
        _timeout_ms: u64,
        _item_id: String,
    ) -> Result<String, ExtensionError> {
        Err(ExtensionError::Closed)
    }

    pub(crate) fn is_closed(&self) -> bool {
        true
    }

    pub(crate) fn call_post_process(
        &self,
        _arguments: &str,
        _timeout_ms: u64,
        _item_id: &str,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, ExtensionError> {
        Err(ExtensionError::Closed)
    }

    pub(crate) fn network_session(&self) -> Option<Arc<morphie_network::NetworkSession>> {
        self.network.clone()
    }

    pub(crate) fn call_download_provider(
        &self,
        _arguments: &str,
        _item_id: &str,
        _resolution_timeout_ms: u64,
        _lease: Option<Arc<RequestLease>>,
    ) -> Result<String, (ExtensionError, bool)> {
        Err((ExtensionError::Closed, false))
    }

    #[doc(hidden)]
    pub fn call_download(
        &self,
        _method: &str,
        _arguments_json: &str,
        _lease: Option<Arc<RequestLease>>,
        _resolution_timeout_ms: u64,
    ) -> Result<String, ExtensionError> {
        Err(ExtensionError::Closed)
    }

    pub fn download_state(&self) -> Arc<morphie_core::downloads::DownloadState> {
        Arc::clone(&self.downloads)
    }

    pub(crate) fn has_device_session(&self) -> bool {
        false
    }

    pub(crate) fn device_challenge(&self) -> Option<crate::auth::PendingAuthRequest> {
        None
    }

    pub fn preflight_signed_session(
        &self,
        _lease: Option<Arc<RequestLease>>,
        _timeout_ms: u64,
    ) -> Result<bool, ExtensionError> {
        Err(ExtensionError::Closed)
    }

    pub fn take_verification_url(&self) -> String {
        String::new()
    }

    pub fn shutdown(&self) {}
}

#[allow(dead_code)]
pub(crate) fn lifecycle_result(
    method: &str,
    output: Result<String, ExtensionError>,
) -> Result<(), ExtensionError> {
    let result: serde_json::Value = serde_json::from_str(&output?)
        .map_err(|error| ExtensionError::Script(error.to_string()))?;
    if result["success"] == false {
        return Err(ExtensionError::Script(format!(
            "{method} failed: {}",
            result["error"].as_str().unwrap_or("unknown error")
        )));
    }
    Ok(())
}
