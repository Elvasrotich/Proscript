
import sqlite3
import logging
from contextlib import contextmanager
from pathlib import Path
from typing import Optional, Any


class DatabaseManager:
    def __init__(self, database_path: str):
        self.database_path = Path(database_path)
        self.logger = logging.getLogger(self.__class__.__name__)
        self.connection = None

    def connect(self):
        self.database_path.parent.mkdir(parents=True, exist_ok=True)
        self.connection = sqlite3.connect(self.database_path)
        self.connection.row_factory = sqlite3.Row
        self.connection.execute("PRAGMA foreign_keys = ON")
        return self.connection

    def disconnect(self):
        if self.connection is not None:
            self.connection.close()
            self.connection = None

    @contextmanager
    def transaction(self):
        if self.connection is None:
            raise RuntimeError("Database connection has not been initialized")
        try:
            yield self.connection
            self.connection.commit()
        except Exception:
            self.connection.rollback()
            self.logger.exception("Database transaction failed and was rolled back")
            raise

    def initialize_schema(self):
        statements = [
            "CREATE TABLE IF NOT EXISTS users (id TEXT PRIMARY KEY, email TEXT UNIQUE NOT NULL)",
            "CREATE TABLE IF NOT EXISTS products (id TEXT PRIMARY KEY, name TEXT NOT NULL, price REAL NOT NULL)",
            "CREATE TABLE IF NOT EXISTS orders (id TEXT PRIMARY KEY, user_id TEXT NOT NULL, total REAL NOT NULL, FOREIGN KEY(user_id) REFERENCES users(id))"
        ]
        with self.transaction() as connection:
            for statement in statements:
                connection.execute(statement)

    def execute(self, query: str, parameters: tuple = ()) -> int:
        with self.transaction() as connection:
            cursor = connection.execute(query, parameters)
            return cursor.rowcount

    def fetch_one(self, query: str, parameters: tuple = ()) -> Optional[dict]:
        if self.connection is None:
            raise RuntimeError("Database connection is not available")
        result = self.connection.execute(query, parameters).fetchone()
        return dict(result) if result else None

    def fetch_all(self, query: str, parameters: tuple = ()) -> list:
        if self.connection is None:
            raise RuntimeError("Database connection is not available")
        rows = self.connection.execute(query, parameters).fetchall()
        return [dict(row) for row in rows]

    def health_check(self) -> bool:
        try:
            return self.connection.execute("SELECT 1").fetchone()[0] == 1
        except (AttributeError, sqlite3.Error):
            return False
