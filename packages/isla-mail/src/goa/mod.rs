//! GNOME Online Accounts over the session bus: the Google accounts
//! (ObjectManager), their access tokens (OAuth2Based) and credential
//! checks (Account.EnsureCredentials).

pub mod tokens;
pub mod watch;

use std::collections::HashMap;
use std::sync::Mutex;

use zbus::blocking::Connection;
use zbus::zvariant::{OwnedObjectPath, OwnedValue};

use crate::model::Account;
use crate::proto::Failure;
use tokens::TokenSource;

pub const SERVICE: &str = "org.gnome.OnlineAccounts";
pub const ROOT: &str = "/org/gnome/OnlineAccounts";
const ACCOUNT: &str = "org.gnome.OnlineAccounts.Account";
const OAUTH2: &str = "org.gnome.OnlineAccounts.OAuth2Based";

type Properties = HashMap<String, OwnedValue>;
type Objects = HashMap<OwnedObjectPath, HashMap<String, Properties>>;

/// The session bus, opened on first use and kept.
pub fn connection() -> Result<Connection, Failure> {
    static CONNECTION: Mutex<Option<Connection>> = Mutex::new(None);
    let mut slot = CONNECTION.lock().unwrap_or_else(std::sync::PoisonError::into_inner);
    if let Some(connection) = &*slot {
        return Ok(connection.clone());
    }
    let connection =
        Connection::session().map_err(|error| Failure::new("goa", format!("session bus: {error}")))?;
    *slot = Some(connection.clone());
    Ok(connection)
}

/// Every Google account GOA has, in GOA's order (by id).
pub fn accounts() -> Result<Vec<Account>, Failure> {
    let reply = connection()?
        .call_method(
            Some(SERVICE),
            ROOT,
            Some("org.freedesktop.DBus.ObjectManager"),
            "GetManagedObjects",
            &(),
        )
        .map_err(failure)?;
    let objects: Objects = reply.body().deserialize().map_err(|error| Failure::new("goa", error))?;
    let mut list: Vec<Account> =
        objects.values().filter_map(|interfaces| account(interfaces.get(ACCOUNT)?)).collect();
    list.sort_by(|a, b| a.id.cmp(&b.id));
    Ok(list)
}

/// An `org.gnome.OnlineAccounts.Account`'s properties as an `Account`, if
/// it is a Google one: `mailOff` when Mail is off for it, `reauth` when
/// GOA needs a sign in, else `ok` until a connection says otherwise.
pub fn account(props: &Properties) -> Option<Account> {
    if text(props, "ProviderType") != "google" {
        return None;
    }
    let email = match text(props, "PresentationIdentity") {
        empty if empty.is_empty() => text(props, "Identity"),
        email => email,
    };
    let mail_enabled = !flag(props, "MailDisabled");
    let attention = flag(props, "AttentionNeeded");
    let state = if !mail_enabled {
        "mailOff"
    } else if attention {
        "reauth"
    } else {
        "ok"
    };
    Some(Account {
        id: text(props, "Id"),
        kind: kind(&email).to_owned(),
        email,
        mail_enabled,
        attention,
        state: state.into(),
        ..Account::default()
    })
}

/// "google" for a personal address, "workspace" for any other domain.
pub fn kind(email: &str) -> &'static str {
    let domain = email.rsplit_once('@').map(|(_, d)| d.to_ascii_lowercase()).unwrap_or_default();
    if matches!(domain.as_str(), "gmail.com" | "googlemail.com") { "google" } else { "workspace" }
}

fn text(props: &Properties, key: &str) -> String {
    props.get(key).and_then(|v| <&str>::try_from(&**v).ok()).unwrap_or_default().to_owned()
}

fn flag(props: &Properties, key: &str) -> bool {
    props.get(key).and_then(|v| bool::try_from(&**v).ok()).unwrap_or(false)
}

fn path(account: &str) -> String {
    format!("{ROOT}/Accounts/{account}")
}

/// A GOA D-Bus error as a protocol failure: `NotAuthorized` (no or bad
/// credentials) is `reauth`, anything else `goa`.
fn failure(error: zbus::Error) -> Failure {
    match &error {
        zbus::Error::MethodError(name, detail, _) if name.as_str().ends_with(".NotAuthorized") => {
            Failure::new("reauth", detail.clone().unwrap_or_else(|| name.to_string()))
        }
        _ => Failure::new("goa", error),
    }
}

/// Tokens straight from GOA, which refreshes them as needed.
pub struct GoaTokens;

impl TokenSource for GoaTokens {
    fn access_token(&self, account: &str) -> Result<(String, i64), Failure> {
        let reply = connection()?
            .call_method(Some(SERVICE), path(account), Some(OAUTH2), "GetAccessToken", &())
            .map_err(failure)?;
        let (token, expires_in): (String, i32) =
            reply.body().deserialize().map_err(|error| Failure::new("goa", error))?;
        Ok((token, i64::from(expires_in)))
    }

    fn ensure_credentials(&self, account: &str) -> Result<(), Failure> {
        connection()?
            .call_method(Some(SERVICE), path(account), Some(ACCOUNT), "EnsureCredentials", &())
            .map_err(failure)?;
        Ok(())
    }
}
