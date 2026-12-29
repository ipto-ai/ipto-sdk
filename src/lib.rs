//! Native IPTO Network client for local applications. Reads use the grant
//! approved with `ipto-network login`. The CLI adapter also uses this module.
pub mod network;
use network::Result;
use serde_json::Value;

const CLIENT: &str = "ipto-network";

/// Read one resource with the current CLI grant. Use an empty ID for lists.
/// Mutation names are rejected locally, before consulting the credential store.
pub async fn read(action: &str, id: &str) -> Result<Value> {
    let (_, write) = network::endpoint(action, id, &Value::Null)?;
    if write {
        return Err("read_only");
    }
    network::call(CLIENT, action, id, Value::Null).await
}

/// Match the active supplier's listings against requests IPTO has shared.
pub async fn requests() -> Result<Value> {
    read("requests", "").await
}

/// Get one visible brief using its UUID.
pub async fn request(id: &str) -> Result<Value> {
    read("request", id).await
}

/// Review metadata locally. A listing never grants access to the source data.
/// The returned object owns the exact payload the caller can inspect and send.
pub struct Preview {
    action: &'static str,
    id: String,
    data: Value,
}

impl Preview {
    fn new(action: &'static str, id: &str, data: Value) -> Result<Self> {
        network::endpoint(action, id, &data)?;
        Ok(Self {
            action,
            id: id.to_owned(),
            data,
        })
    }
    /// Prepare a private draft, without sending it.
    pub fn draft(metadata: Value) -> Result<Self> {
        Self::new("draft", "", metadata)
    }
    /// Prepare the first non-binding response to a request.
    pub fn response(id: &str, metadata: Value) -> Result<Self> {
        Self::new("respond", id, metadata)
    }
    /// Identify the exact reviewed draft to submit to IPTO.
    pub fn submission(id: &str, updated_at: &str) -> Result<Self> {
        Self::new("submit", id, serde_json::json!({"updated_at":updated_at}))
    }
    pub fn payload(&self) -> &Value {
        &self.data
    }
    /// Call only after showing the supplier the exact payload and target.
    pub async fn confirm(self) -> Result<Value> {
        network::call(CLIENT, self.action, &self.id, self.data).await
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;
    #[tokio::test]
    async fn read_cannot_write() {
        for action in ["logout", "draft", "submit", "respond", "auth/token"] {
            assert!(read(action, "").await.is_err());
        }
    }
    #[test]
    fn preview_is_local_and_exact() {
        let fields = json!({"kind":"dataset","name":"Fictional invoices","modality":"tabular"});
        assert_eq!(Preview::draft(fields.clone()).unwrap().payload(), &fields);
        assert!(Preview::draft(json!({"filename":"private.csv"})).is_err());
    }
}
