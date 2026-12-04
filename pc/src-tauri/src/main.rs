#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use tauri::{Emitter, LogicalSize, Manager, PhysicalPosition, PhysicalSize, WebviewUrl, WebviewWindowBuilder};

/// Must be `async` on Windows so WebView2 controller creation does not deadlock the main thread.
#[tauri::command]
async fn open_external_stage(app: tauri::AppHandle) -> Result<String, String> {
    if let Some(existing) = app.get_webview_window("stage") {
        let _ = existing.unminimize();
        let _ = existing.show();
        let _ = existing.set_focus();
        return Ok("外接大屏舞台已就绪".into());
    }

    let primary = app.primary_monitor().map_err(|e| e.to_string())?;
    let monitors = app.available_monitors().map_err(|e| e.to_string())?;

    let secondary = monitors.into_iter().find(|m| match &primary {
        Some(p) => m.position().x != p.position().x || m.position().y != p.position().y,
        None => false,
    });

    let mut builder = WebviewWindowBuilder::new(&app, "stage", WebviewUrl::App("stage.html".into()))
        .title("Random · 外接大屏舞台")
        .decorations(secondary.is_none())
        .visible(true);

    if let Some(mon) = &secondary {
        let pos = mon.position();
        let size = mon.size();
        builder = builder
            .position(pos.x as f64, pos.y as f64)
            .inner_size(size.width as f64, size.height as f64);
    } else {
        builder = builder.inner_size(960.0, 620.0).center();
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
async fn close_external_stage(app: tauri::AppHandle) -> Result<(), String> {
    if let Some(win) = app.get_webview_window("stage") {
        let _ = win.set_fullscreen(false);
        win.close().map_err(|e| e.to_string())?;
    }
    Ok(())
}

#[tauri::command]
fn sync_stage(app: tauri::AppHandle, payload: serde_json::Value) -> Result<(), String> {
    if app.get_webview_window("stage").is_some() {
        let _ = app.emit_to("stage", "stage-update", payload);
    }
    Ok(())
}

/// 切换为置顶紧凑胶囊悬浮球（Mini 模式），浮于 PPT / 希沃白板之上随时点名。
#[tauri::command]
async fn enter_mini_mode(app: tauri::AppHandle) -> Result<(), String> {
    let win = app
        .get_webview_window("main")
        .ok_or_else(|| "主窗口不可用".to_string())?;
    let _ = win.unmaximize();
    let _ = win.set_min_size(Some(LogicalSize::new(320.0, 56.0)));
    let _ = win.set_decorations(false);
    let _ = win.set_resizable(false);
    let _ = win.set_always_on_top(true);
    let _ = win.set_size(LogicalSize::new(352.0, 60.0));

    if let Ok(Some(mon)) = win.current_monitor() {
        let scale = mon.scale_factor();
        let area = mon.work_area();
        let w_px = (352.0 * scale).round() as i32;
        let margin_px = (24.0 * scale).round() as i32;
        let x = area.position.x + area.size.width as i32 - w_px - margin_px;
        let y = area.position.y + margin_px;
        let _ = win.set_position(PhysicalPosition::new(x, y));
    }
    Ok(())
}

/// 退出 Mini 悬浮球模式并恢复完整主窗口。
#[tauri::command]
async fn exit_mini_mode(app: tauri::AppHandle) -> Result<(), String> {
    let win = app
        .get_webview_window("main")
        .ok_or_else(|| "主窗口不可用".to_string())?;
    let _ = win.set_always_on_top(false);
    let _ = win.set_decorations(true);
    let _ = win.set_resizable(true);
    let _ = win.set_min_size(Some(LogicalSize::new(760.0, 560.0)));
    let _ = win.set_size(LogicalSize::new(1120.0, 780.0));
    let _ = win.center();
    let _ = win.set_focus();
    Ok(())
}

fn main() {
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![
            open_external_stage,
            close_external_stage,
            sync_stage,
            enter_mini_mode,
            exit_mini_mode
        ])
        .run(tauri::generate_context!())
        .expect("error while running Random PC");
}
