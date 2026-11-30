"""Create the database and the two test users. Run once: python seed.py"""
from app.db import SessionLocal, Setting, User, init_db
from app.security import hash_password

init_db()
db = SessionLocal()
users = [
    ("Alex Mercer", "analyst@cyberintel.test", "password123", "analyst"),
    ("Sarah Connor (Lead Admin)", "admin@cyberintel.test", "adminpassword", "admin"),
]
for name, email, pw, role in users:
    if not db.query(User).filter_by(email=email).first():
        db.add(User(name=name, email=email, password_hash=hash_password(pw), role=role))
if not db.get(Setting, "server_alert_level"):
    db.add(Setting(key="server_alert_level", value="High"))
db.commit()
print("seeded:", [u[1] for u in users])
