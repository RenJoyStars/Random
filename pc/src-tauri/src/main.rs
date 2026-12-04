#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use tauri::{Emitter, Manager, PhysicalPosition, PhysicalSize, WebviewUrl, WebviewWindowBuilder};

#[tauri::command]
fn open_external_stage(app: tauri::AppHandle) -> Result<String, String> {
    let primary = app.primary_monitor().map_err(|e| e.to_string())?;
    let monitors = app.available_monitors().map_err(|e| e.to_string())?;

    let secondary = monitors.into_iter().find(|m| match &primary {
        Some(p) => m.position().x != p.position().x || m.position().y != p.position().y,
        None => false,
    });

    if let Some(existing) = app.get_webview_window("stage") {
        let _ = existing.show();
        let _ = existing.set_focus();
        return Ok("外接大屏舞台已就绪".into());
    }

    let mut builder = WebviewWindowBuilder::new(&app, "stage", WebviewUrl::App("stage.html".into()))
        .title("Random · 外接大屏舞台")
        .decorations(secondary.is_none());

    if let Some(mon) = &secondary {
        let pos = mon.position();
        let size = mon.size();
        builder = builder
            .position(pos.x as f64, pos.y as f64)
            .inner_size(size.width as f64, size.height as f64)
            .fullscreen(true);
    } else {
        builder = builder.inner_size(960.0, 600.0).center();
    }

    let win = builder.build().map_err(|e| e.to_string())?;
    if let Some(mon) = secondary {
        let pos = mon.position();
        let size = mon.size();
        let _ = win.set_position(PhysicalPosition::new(pos.x, pos.y));
        let _ = win.set_size(PhysicalSize::new(size.width, size.height));
        let _ = win.set_fullscreen(true);
        Ok("已自动识别教室副屏并全屏弹出大屏舞台".into())
    } else {
        Ok("未检测到外接副屏，已在本机弹出大屏预览窗".into())
    }
}

#[tauri::command]
fn sync_stage(app: tauri::AppHandle, payload: serde_json::Value) -> Result<(), String> {
    app.emit_to("stage", "stage-update", payload)
        .map_err(|e| e.to_string())
}

fn main() {
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![open_external_stage, sync_stage])
        .run(tauri::generate_context!())
        .expect("error while running Random PC");
}
