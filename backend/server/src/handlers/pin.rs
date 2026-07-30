use crate::state::AppState;
use actix_web::{HttpResponse, Responder, web};
use ducia_core::doc::model::PinRequest;

/// PUT /api/cats/{id}/pin — 置顶/取消置顶文档
pub async fn set_pin(
    path: web::Path<String>,
    req: web::Json<PinRequest>,
    state: web::Data<AppState>,
) -> impl Responder {
    let id = path.into_inner();
    let storage = match state.plugins.storage() {
        Some(s) => s,
        None => {
            return HttpResponse::InternalServerError().json(serde_json::json!({"success": false}));
        }
    };

    match storage
        .update_meta(&id, None, None, None, Some(req.pinned))
        .await
    {
        Ok(()) => HttpResponse::Ok().json(serde_json::json!({"success": true})),
        Err(e) => HttpResponse::InternalServerError().json(serde_json::json!({
            "success": false, "message": e.to_string()
        })),
    }
}
