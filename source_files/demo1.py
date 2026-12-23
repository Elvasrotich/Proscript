
import hashlib
import secrets
import time
from datetime import datetime, timedelta, timezone
from dataclasses import dataclass, field
from typing import Optional


@dataclass
class UserAccount:
    user_id: str
    email: str
    password_hash: str
    is_active: bool = True
    created_at: datetime = field(default_factory=lambda: datetime.now(timezone.utc))


class AuthenticationService:
    def __init__(self, session_duration: int = 3600):
        self.users = {}
        self.sessions = {}
        self.session_duration = session_duration
        self.failed_attempts = {}
        self.maximum_attempts = 5

    def hash_password(self, password: str) -> str:
        return hashlib.sha256(password.encode("utf-8")).hexdigest()

    def register_user(self, email: str, password: str) -> UserAccount:
        normalized_email = email.strip().lower()
        if normalized_email in self.users:
            raise ValueError("An account with this email already exists")
        if len(password) < 10:
            raise ValueError("Password must contain at least ten characters")
        account = UserAccount(secrets.token_hex(12), normalized_email, self.hash_password(password))
        self.users[normalized_email] = account
        return account

    def authenticate(self, email: str, password: str) -> Optional[str]:
        normalized_email = email.strip().lower()
        account = self.users.get(normalized_email)
        if account is None or not account.is_active:
            return None
        if self.failed_attempts.get(normalized_email, 0) >= self.maximum_attempts:
            raise PermissionError("Authentication temporarily restricted")
        if account.password_hash != self.hash_password(password):
            self.failed_attempts[normalized_email] = self.failed_attempts.get(normalized_email, 0) + 1
            return None
        self.failed_attempts[normalized_email] = 0
        session_token = secrets.token_urlsafe(32)
        self.sessions[session_token] = {"user_id": account.user_id, "expires_at": time.time() + self.session_duration}
        return session_token

    def validate_session(self, session_token: str) -> Optional[str]:
        session = self.sessions.get(session_token)
        if session is None or session["expires_at"] < time.time():
            self.sessions.pop(session_token, None)
            return None
        return session["user_id"]

    def revoke_session(self, session_token: str) -> bool:
        return self.sessions.pop(session_token, None) is not None

    def deactivate_account(self, email: str) -> bool:
        account = self.users.get(email.strip().lower())
        if account is None:
            return False
        account.is_active = False
        return True
