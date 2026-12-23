
from dataclasses import dataclass, field
from datetime import datetime, timezone
from typing import Optional


@dataclass
class Product:
    product_id: str
    name: str
    description: str
    price: float
    category: str
    stock_quantity: int = 0
    tags: list = field(default_factory=list)
    created_at: datetime = field(default_factory=lambda: datetime.now(timezone.utc))


class ProductCatalog:
    def __init__(self):
        self.products = {}
        self.categories = set()

    def add_product(self, product: Product) -> Product:
        if product.product_id in self.products:
            raise ValueError("Product identifier already exists")
        if product.price < 0 or product.stock_quantity < 0:
            raise ValueError("Price and inventory cannot be negative")
        self.products[product.product_id] = product
        self.categories.add(product.category.lower())
        return product

    def get_product(self, product_id: str) -> Optional[Product]:
        return self.products.get(product_id)

    def search_products(self, keyword: str) -> list:
        search_term = keyword.strip().lower()
        return [product for product in self.products.values() if search_term in product.name.lower() or search_term in product.description.lower()]

    def filter_by_category(self, category: str) -> list:
        normalized_category = category.strip().lower()
        return [product for product in self.products.values() if product.category.lower() == normalized_category]

    def update_inventory(self, product_id: str, quantity: int) -> Product:
        product = self.get_product(product_id)
        if product is None:
            raise LookupError("Requested product was not found")
        if product.stock_quantity + quantity < 0:
            raise ValueError("Insufficient inventory for requested adjustment")
        product.stock_quantity += quantity
        return product

    def update_price(self, product_id: str, new_price: float) -> Product:
        product = self.get_product(product_id)
        if product is None or new_price < 0:
            raise ValueError("Invalid product or price")
        product.price = round(new_price, 2)
        return product

    def get_available_products(self) -> list:
        return [product for product in self.products.values() if product.stock_quantity > 0]

    def calculate_catalog_value(self) -> float:
        return sum(product.price * product.stock_quantity for product in self.products.values())
