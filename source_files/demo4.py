
import json
import logging
from dataclasses import dataclass
from datetime import datetime, timezone
from typing import Any, Optional


@dataclass
class APIResponse:
    status_code: int
    message: str
    data: Optional[dict] = None
    timestamp: datetime = None

    def to_dict(self) -> dict:
        return {
            "status_code": self.status_code,
            "message": self.message,
            "data": self.data or {},
            "timestamp": (self.timestamp or datetime.now(timezone.utc)).isoformat()
        }


class RequestHandler:
    def __init__(self, authentication_service, product_catalog):
        self.authentication_service = authentication_service
        self.product_catalog = product_catalog
        self.logger = logging.getLogger("api.request_handler")

    def authenticate_request(self, headers: dict) -> Optional[str]:
        authorization = headers.get("Authorization", "")
        if not authorization.startswith("Bearer "):
            return None
        token = authorization.removeprefix("Bearer ").strip()
        return self.authentication_service.validate_session(token)

    def get_products(self, query_parameters: dict) -> APIResponse:
        keyword = query_parameters.get("search", "").strip()
        category = query_parameters.get("category", "").strip()
        if keyword:
            products = self.product_catalog.search_products(keyword)
        elif category:
            products = self.product_catalog.filter_by_category(category)
        else:
            products = list(self.product_catalog.products.values())
        product_data = [{"id": item.product_id, "name": item.name, "price": item.price} for item in products]
        return APIResponse(200, "Products retrieved successfully", {"products": product_data})

    def get_product_details(self, product_id: str) -> APIResponse:
        product = self.product_catalog.get_product(product_id)
        if product is None:
            return APIResponse(404, "The requested product does not exist")
        return APIResponse(200, "Product details retrieved", {"product": product.__dict__})

    def handle_error(self, error: Exception) -> APIResponse:
        self.logger.exception("An API request failed")
        return APIResponse(500, "An unexpected server error occurred", {"error_type": type(error).__name__})

    def serialize_response(self, response: APIResponse) -> str:
        return json.dumps(response.to_dict(), default=str, indent=2)
