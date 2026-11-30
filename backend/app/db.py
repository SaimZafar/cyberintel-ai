import json
from datetime import datetime, timezone

from sqlalchemy import (Boolean, Column, DateTime, Float, ForeignKey, Integer,
                        String, Text, create_engine)
from sqlalchemy.orm import declarative_base, relationship, sessionmaker

from .config import DATABASE_URL

engine = create_engine(DATABASE_URL, connect_args={"check_same_thread": False}
                       if DATABASE_URL.startswith("sqlite") else {})
SessionLocal = sessionmaker(bind=engine, autoflush=False)
Base = declarative_base()


def now():
    return datetime.now(timezone.utc)


def iso(dt):
    """Always send UTC with a Z so the app parses it the same way everywhere."""
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


class User(Base):
    __tablename__ = "users"
    id = Column(Integer, primary_key=True)
    name = Column(String, nullable=False)
    email = Column(String, unique=True, nullable=False, index=True)
    password_hash = Column(String, nullable=False)
    role = Column(String, nullable=False, default="analyst")   # analyst | admin

    def to_dict(self):
        return {"id": self.id, "name": self.name, "email": self.email, "role": self.role}


class Incident(Base):
    __tablename__ = "incidents"
    id = Column(Integer, primary_key=True)
    source_id = Column(String, nullable=False, index=True)
    service = Column(String, default="-")
    attack_category = Column(String, nullable=False, index=True)
    attack_family = Column(String)
    name_is_confident = Column(Boolean, default=True)
    name_confidence = Column(Float, default=0.0)
    p_attack = Column(Float, default=0.0)
    confidence = Column(Float, nullable=False)
    anomaly_score = Column(Float, nullable=False)
    severity_score = Column(Float, nullable=False)
    severity_level = Column(String, nullable=False, index=True)
    status = Column(String, nullable=False, default="New", index=True)
    created_at = Column(DateTime(timezone=True), default=now, index=True)
    evidence_json = Column(Text, nullable=False)     # the full /detect response
    notes = relationship("Note", back_populates="incident", order_by="Note.id.desc()",
                         cascade="all, delete-orphan")

    def to_dict(self, with_notes=True):
        ev = json.loads(self.evidence_json)
        d = {
            "id": self.id,
            "source_id": self.source_id,
            "attack_category": self.attack_category,
            "attack_family": self.attack_family,
            "name_is_confident": bool(self.name_is_confident),
            "confidence": self.confidence,
            "anomaly_score": self.anomaly_score,
            "severity_score": self.severity_score,
            "severity_level": self.severity_level,
            "severity_breakdown": ev.get("severity_breakdown"),
            "status": self.status,
            "created_at": iso(self.created_at),
            "top_features": ev.get("top_features", []),
            "explanation_text": ev.get("explanation_text", ""),
            "suggested_steps": ev.get("suggested_steps", []),
            "explanation_source": ev.get("explanation_source", "template"),
            "model_version": ev.get("model_version", "v1"),
        }
        if with_notes:
            d["notes"] = [n.to_dict() for n in self.notes]
        return d


class Note(Base):
    __tablename__ = "notes"
    id = Column(Integer, primary_key=True)
    incident_id = Column(Integer, ForeignKey("incidents.id"), nullable=False, index=True)
    user_name = Column(String, nullable=False)
    note_text = Column(Text, nullable=False)
    created_at = Column(DateTime(timezone=True), default=now)
    incident = relationship("Incident", back_populates="notes")

    def to_dict(self):
        return {"id": self.id, "user_name": self.user_name,
                "note_text": self.note_text, "created_at": iso(self.created_at)}


class Setting(Base):
    __tablename__ = "settings"
    key = Column(String, primary_key=True)
    value = Column(String, nullable=False)


class Counter(Base):
    """Events processed, including the ones that did not become incidents."""
    __tablename__ = "counters"
    key = Column(String, primary_key=True)
    value = Column(Integer, nullable=False, default=0)


def init_db():
    Base.metadata.create_all(engine)