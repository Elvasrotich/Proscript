
from dataclasses import dataclass, field
from datetime import datetime, timezone
from enum import Enum
from typing import Optional
import secrets


class OrderStatus(Enum):
    PENDING = "pending"
    CONFIRMED = "confirmed"
    PROCESSING = "processing"
    COMPLETED = "completed"
    CANCELLED = "cancelled"


@dataclass
class Order:
    order_id: str
    customer_id: str
    items: list
    total_amount: float
    status: OrderStatus = OrderStatus.PENDING
    created_at: datetime = field(default_factory=lambda: datetime.now(timezone.utc))


class OrderManager:
    def __init__(self, product_catalog):
        self.product_catalog = product_catalog
        self.orders = {}

    def create_order(self, customer_id: str, requested_items: list) -> Order:
        if not customer_id or not requested_items:
            raise ValueError("A customer and at least one product are required")
        order_items = []
        total_amount = 0.0
        for item in requested_items:
            product = self.product_catalog.get_product(item["product_id"])
            quantity = int(item["quantity"])
            if product is None or quantity <= 0 or product.stock_quantity < quantity:
                raise ValueError("Invalid product or insufficient inventory")
            order_items.append({"product_id": product.product_id, "quantity": quantity, "unit_price": product.price})
            total_amount += product.price * quantity
        order = Order(secrets.token_hex(12), customer_id, order_items, round(total_amount, 2))
        self.orders[order.order_id] = order
        return order

    def confirm_order(self, order_id: str) -> Order:
        order = self.get_order(order_id)
        if order.status != OrderStatus.PENDING:
            raise ValueError("Only pending orders can be confirmed")
        for item in order.items:
            self.product_catalog.update_inventory(item["product_id"], -item["quantity"])
        order.status = OrderStatus.CONFIRMED
        return order

    def get_order(self, order_id: str) -> Order:
        order = self.orders.get(order_id)
        if order is None:
            raise LookupError("Order could not be found")
        return order

    def cancel_order(self, order_id: str) -> Order:
        order = self.get_order(order_id)
        if order.status not in (OrderStatus.PENDING, OrderStatus.CONFIRMED):
            raise ValueError("This order can no longer be cancelled")
        if order.status == OrderStatus.CONFIRMED:
            for item in order.items:
                self.product_catalog.update_inventory(item["product_id"], item["quantity"])
        order.status = OrderStatus.CANCELLED
        return order

    def list_customer_orders(self, customer_id: str) -> list:
        return [order for order in self.orders.values() if order.customer_id == customer_id]

    def calculate_revenue(self) -> float:
        completed = [order.total_amount for order in self.orders.values() if order.status == OrderStatus.COMPLETED]
        return round(sum(completed), 2)
