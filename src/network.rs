//! Shared IPTO supplier client. See https://github.com/ipto-ai/ipto-sdk.
//! No browser cookies, API keys, or bearer tokens cross the UI boundary.
use keyring::{Entry, Error};
use serde_json::Value;

use serde_json::json;
use std::time::Duration;

pub type Result<T> = std::result::Result<T, &'static str>;

pub fn origin() -> Result<&'static str> {
    match std::env::var("IPTO_NETWORK_ENV").as_deref() {
        Err(std::env::VarError::NotPresent) | Ok("production") => Ok("https://network.ipto.ai"),
        Ok("test") => Ok("https://network-test.ipto.ai"),
        Ok("next-test") => Ok("https://next-test.ipto.ai"),
        Ok("local") => Ok("http://localhost:8787"),
        #[cfg(debug_assertions)]
        Ok("smoke") => Ok("http://localhost:8898"),
        _ => Err("invalid_environment"),
    }
}

pub fn valid_id(id: &str) -> bool {
    id.len() == 36
        && id.bytes().enumerate().all(|(i, b)| {
            if matches!(i, 8 | 13 | 18 | 23) {
                b == b'-'
            } else {
                b.is_ascii_hexdigit()
            }
        })
}

fn allowed(data: &Value, fields: &[&str]) -> bool {
    data.as_object().is_some_and(|obj| {
        obj.iter().all(|(k, v)| {
            fields.contains(&k.as_str())
                && match k.as_str() {
                    "regions" | "languages" => {
                        v.as_array().is_some_and(|a| a.iter().all(Value::is_string))
                    }
                    "price" => v.is_null() || v.is_number(),
                    "listing_id" => v.is_null() || v.as_str().is_some_and(valid_id),
                    _ => v.is_string(),
                }
        })
    })
}

// Reject unknown fields *before* transmission (e.g. a local DMT offer,
// filename or fingerprint supplied instead of a network listing).
pub fn endpoint(action: &str, id: &str, data: &Value) -> Result<(String, bool)> {
    let path = match action {
        "me" | "listings" | "profile" | "requests" | "drives" | "responses" | "offers"
        | "orders" => return Ok((action.to_owned(), false)),
        "request" if valid_id(id) => return Ok((format!("requests/{id}"), false)),
        "draft"
            if allowed(
                data,
                &[
                    "name",
                    "kind",
                    "summary",
                    "modality",
                    "regions",
                    "languages",
                    "rights_basis",
                    "personal_data",
                    "volume",
                    "volume_unit",
                ],
            ) =>
        {
            "listings".to_owned()
        }
        "submit" if valid_id(id) && allowed(data, &["updated_at"]) => {
            format!("listings/{id}/submit")
        }
        "respond"
            if valid_id(id)
                && allowed(
                    data,
                    &["note", "listing_id", "price", "price_unit", "currency"],
                ) =>
        {
            format!("requests/{id}/respond")
        }
        "logout" => "auth/logout".to_owned(),
        _ => return Err("invalid_input"),
    };
    Ok((path, true))
}

async fn credential<T: Send + 'static>(
    app: &'static str,
    op: impl FnOnce(Entry) -> Result<T> + Send + 'static,
) -> Result<T> {
    tokio::task::spawn_blocking(move || {
        let entry =
            Entry::new(&format!("ai.ipto.network.{}", origin()?), app).map_err(|_| "keyring")?;
        op(entry)
    })
    .await
    .map_err(|_| "keyring")?
}

async fn send(path: &str, body: Option<&Value>, token: Option<&str>) -> Result<Value> {
    let client = reqwest::Client::builder()
        .timeout(Duration::from_secs(25))
        .redirect(reqwest::redirect::Policy::none())
        .build()
        .map_err(|_| "unavailable")?;
    let url = format!("{}/api/v1/{path}", origin()?);
    let mut req = match body {
        Some(data) => client.post(url).json(data),
        None => client.get(url),
    };
    if let Some(t) = token {
        req = req.bearer_auth(t);
    }
    let res = req.send().await.map_err(|_| "unavailable")?;
    let status = res.status();
    let value: Value = res.json().await.map_err(|_| "unavailable")?;
    if status.is_success() {
        return Ok(value);
    }
    let code = value["error"].as_str().unwrap_or_default();
    // Do not propagate an arbitrary server error body to logs or terminals.
    let known = [
        "sign_in",
        "terms",
        "authorization_pending",
        "expired_token",
        "slow_down",
        "role",
        "business_paused",
        "not_checked",
        "not_seller",
        "not_found",
        "closed",
        "invalid_response",
        "refresh_response",
        "refresh_listing",
        "review_on_web",
        "invalid_listing",
        "incomplete_listing",
        "too_large",
    ];
    Err(known
        .into_iter()
        .find(|s| *s == code)
        .unwrap_or("unavailable"))
}

pub struct Login {
    secret: String,
    pub display: Value,
}

impl Login {
    pub async fn start(app: &'static str) -> Result<Self> {
        let v = send("auth/device", Some(&json!({"client":app})), None).await?;
        let secret = v["device_code"].as_str().ok_or("unavailable")?.to_owned();
        let code = v["user_code"].as_str().ok_or("unavailable")?;
        if code.len() != 9 || !code.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-') {
            return Err("unavailable");
        }
        Ok(Self {
            secret,
            display: json!({
                "user_code": code, "verification_uri": format!("{}/connect",origin()?),
                "interval": 5, "expires_in": 900
            }),
        })
    }

    pub async fn poll(&self, app: &'static str) -> Result<Value> {
        let v = match send(
            "auth/token",
            Some(&json!({"device_code": self.secret})),
            None,
        )
        .await
        {
            Err("authorization_pending") => return Ok(json!({"pending":true})),
            result => result?,
        };
        let token = v["access_token"].as_str().ok_or("unavailable")?.to_owned();
        let save = token.clone();
        if credential(app, move |e| e.set_password(&save).map_err(|_| "keyring"))
            .await
            .is_err()
        {
            let _ = send("auth/logout", Some(&json!({})), Some(&token)).await;
            return Err("keyring");
        }
        Ok(json!({"connected":true}))
    }
}

pub async fn call(app: &'static str, action: &str, id: &str, data: Value) -> Result<Value> {
    let (path, post) = endpoint(action, id, &data)?;
    let token = credential(app, |e| {
        e.get_password().map_err(|e| match e {
            Error::NoEntry => "sign_in",
            _ => "keyring",
        })
    })
    .await?;
    let body = if action == "logout" { json!({}) } else { data };
    let response = send(&path, post.then_some(&body), Some(&token)).await;
    if action == "logout" || matches!(response, Err("sign_in")) {
        credential(app, move |e| {
            match e.get_password() {
                Ok(current) if current == token => e.delete_credential().map_err(|_| "keyring")?,
                Ok(_) | Err(Error::NoEntry) => (),
                Err(_) => return Err("keyring"),
            }
            Ok(())
        })
        .await?;
        if action == "logout" && response.is_err() && !matches!(response, Err("sign_in")) {
            return Err("revoke_in_account");
        }
    }
    response
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn only_supplier_actions_and_safe_metadata() {
        let id = "aebc5ade-6443-43da-8565-30613cdc05ae";
        assert!(endpoint("request", id, &Value::Null).is_ok());
        for bad in ["../auth", "foo?x", "https://example.org"] {
            assert!(endpoint("respond", bad, &json!({})).is_err());
        }
        assert!(endpoint("draft", "", &json!({"name":"Examples","languages":["en"]})).is_ok());
        for data in [
            json!({"hash":"private"}),
            json!({"name":{"path":"secret"}}),
            json!({"languages":[{"x":true}]}),
        ] {
            assert!(endpoint("draft", "", &data).is_err());
        }
        assert!(endpoint("api/supply", "", &Value::Null).is_err());
    }
}
