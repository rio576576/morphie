//! Disabled extension repository stub. `registry.json` fetching and remote
//! extension package downloads have been removed from Morphie.

use morphie_network::NetworkService;
use std::collections::BTreeMap;
use std::path::{Path, PathBuf};
use std::sync::Arc;
use std::sync::atomic::AtomicBool;

#[derive(Clone, Debug, thiserror::Error)]
#[error("{0}")]
pub struct RepositoryError(pub String);

#[derive(Clone, Default)]
pub struct ExtensionRepository;

impl ExtensionRepository {
    pub fn with_network(
        _cache_dir: &Path,
        _network: Arc<NetworkService>,
    ) -> Result<Self, RepositoryError> {
        Ok(Self)
    }

    pub(crate) fn attach_environment(self, _closed: Arc<AtomicBool>) -> Self {
        self
    }

    pub fn resolve_registry_url(&self, _input: &str) -> Result<String, RepositoryError> {
        Err(RepositoryError(
            "extension repository is disabled".to_owned(),
        ))
    }

    pub fn set_registry_urls(&self, _inputs: &[String]) -> Result<(), RepositoryError> {
        Ok(())
    }

    pub fn catalog(
        &self,
        _force_refresh: bool,
        _installed: &BTreeMap<String, String>,
    ) -> Result<String, RepositoryError> {
        Ok(r#"{"sources":[],"extensions":[]}"#.to_owned())
    }

    pub fn download(
        &self,
        _extension_id: &str,
        _destination_dir: &Path,
        _registry_url: &str,
    ) -> Result<PathBuf, RepositoryError> {
        Err(RepositoryError(
            "extension repository is disabled".to_owned(),
        ))
    }

    pub fn shutdown(&self) {}
}
