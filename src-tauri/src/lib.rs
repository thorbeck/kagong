use serde_json::Value;
use std::ffi::OsStr;
use std::path::{Path, PathBuf};
use std::process::{Command, Output};
use std::time::{SystemTime, UNIX_EPOCH};
use tauri::{AppHandle, Manager};

#[cfg(target_os = "windows")]
use std::os::windows::process::CommandExt;

const CREATE_NO_WINDOW: u32 = 0x0800_0000;

fn powershell_path() -> PathBuf {
    let windows_directory = std::env::var_os("SystemRoot")
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from(r"C:\Windows"));
    windows_directory.join(r"System32\WindowsPowerShell\v1.0\powershell.exe")
}

fn powershell_compatible_path(path: PathBuf) -> PathBuf {
    #[cfg(target_os = "windows")]
    {
        let display = path.to_string_lossy();
        if let Some(stripped) = display.strip_prefix(r"\\?\") {
            return PathBuf::from(stripped);
        }
    }

    path
}

fn kagong_script(app: &AppHandle) -> Result<PathBuf, String> {
    let path = powershell_compatible_path(
        app.path()
            .resource_dir()
            .map_err(|error| format!("Could not locate application resources: {error}"))?
            .join(r"powershell\scripts\Invoke-KagongApp.ps1"),
    );

    if !path.is_file() {
        return Err("The packaged Kagong audit script is missing.".to_string());
    }

    Ok(path)
}

fn run_powershell(arguments: &[&OsStr]) -> Result<Output, String> {
    let mut command = Command::new(powershell_path());
    command.args([
        OsStr::new("-NoLogo"),
        OsStr::new("-NoProfile"),
        OsStr::new("-NonInteractive"),
        OsStr::new("-ExecutionPolicy"),
        OsStr::new("Bypass"),
        OsStr::new("-File"),
    ]);
    command.args(arguments);

    #[cfg(target_os = "windows")]
    command.creation_flags(CREATE_NO_WINDOW);

    command
        .output()
        .map_err(|error| format!("Could not start Windows PowerShell: {error}"))
}

fn output_error(output: &Output) -> String {
    let stderr = String::from_utf8_lossy(&output.stderr).trim().to_string();
    if stderr.is_empty() {
        "The Kagong PowerShell process failed without an error message.".to_string()
    } else {
        format!("Kagong audit failed: {stderr}")
    }
}

fn parse_report_output(output: &[u8]) -> Result<Value, String> {
    let report = serde_json::from_slice::<Value>(output)
        .map_err(|error| format!("Kagong returned unreadable report JSON: {error}"))?;
    if !report.is_object() {
        return Err("Kagong returned a JSON value instead of a report object.".to_string());
    }
    Ok(report)
}

fn is_html_path(path: &Path) -> bool {
    path.extension()
        .and_then(OsStr::to_str)
        .is_some_and(|extension| extension.eq_ignore_ascii_case("html"))
}

fn temporary_report_path() -> PathBuf {
    let nonce = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_nanos();
    powershell_compatible_path(
        std::env::temp_dir().join(format!("kagong-{}-{nonce}.json", std::process::id())),
    )
}

#[tauri::command]
async fn run_audit(app: AppHandle) -> Result<Value, String> {
    tauri::async_runtime::spawn_blocking(move || {
        let script = kagong_script(&app)?;
        let output =
            run_powershell(&[script.as_os_str(), OsStr::new("-Mode"), OsStr::new("audit")])?;

        if !output.status.success() {
            return Err(output_error(&output));
        }

        parse_report_output(&output.stdout)
    })
    .await
    .map_err(|error| format!("The audit task could not finish: {error}"))?
}

#[tauri::command]
async fn export_report(app: AppHandle, report: Value, path: String) -> Result<(), String> {
    tauri::async_runtime::spawn_blocking(move || {
        if !is_html_path(Path::new(&path)) {
            return Err("The export path must use the .html extension.".to_string());
        }

        let report_path = temporary_report_path();
        let serialized = serde_json::to_vec(&report)
            .map_err(|error| format!("Could not prepare the report for export: {error}"))?;
        std::fs::write(&report_path, serialized)
            .map_err(|error| format!("Could not prepare the report for export: {error}"))?;

        let result = kagong_script(&app).and_then(|script| {
            run_powershell(&[
                script.as_os_str(),
                OsStr::new("-Mode"),
                OsStr::new("export"),
                OsStr::new("-ReportPath"),
                report_path.as_os_str(),
                OsStr::new("-HtmlPath"),
                OsStr::new(&path),
            ])
        });
        let remove_result = std::fs::remove_file(&report_path);
        let output = result?;

        if let Err(error) = remove_result {
            return Err(format!(
                "Could not remove the temporary report file: {error}"
            ));
        }
        if !output.status.success() {
            return Err(output_error(&output));
        }

        Ok(())
    })
    .await
    .map_err(|error| format!("The export task could not finish: {error}"))?
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_dialog::init())
        .plugin(tauri_plugin_updater::Builder::new().build())
        .invoke_handler(tauri::generate_handler![run_audit, export_report])
        .setup(|app| {
            if cfg!(debug_assertions) {
                app.handle().plugin(
                    tauri_plugin_log::Builder::default()
                        .level(log::LevelFilter::Info)
                        .build(),
                )?;
            }
            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("error while building tauri application");
}

#[cfg(test)]
mod tests {
    use super::{is_html_path, parse_report_output};
    use std::path::{Path, PathBuf};

    #[test]
    fn accepts_report_objects_only() {
        let report = parse_report_output(br#"{"schemaVersion":"1.2"}"#).expect("report object");
        assert_eq!(report["schemaVersion"], "1.2");
        assert!(parse_report_output(br#"[]"#).is_err());
        assert!(parse_report_output(b"not-json").is_err());
    }

    #[test]
    fn accepts_html_export_paths_case_insensitively() {
        assert!(is_html_path(Path::new(r"C:\reports\kagong.html")));
        assert!(is_html_path(Path::new(r"C:\reports\kagong.HTML")));
        assert!(!is_html_path(Path::new(r"C:\reports\kagong.json")));
        assert!(!is_html_path(Path::new(r"C:\reports\kagong")));
    }

    #[cfg(target_os = "windows")]
    #[test]
    fn removes_windows_verbatim_prefix_for_powershell() {
        assert_eq!(
            super::powershell_compatible_path(PathBuf::from(r"\\?\C:\Kagong\script.ps1")),
            PathBuf::from(r"C:\Kagong\script.ps1")
        );
    }
}
