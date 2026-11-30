import os

DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///./cyberintel.db")
JWT_SECRET = os.getenv("JWT_SECRET", "dev-secret-change-me-before-any-real-deployment")
JWT_HOURS = int(os.getenv("JWT_HOURS", "12"))
AI_URL = os.getenv("AI_URL", "http://127.0.0.1:8000")      # the /detect service in ai/
WORKER_KEY = os.getenv("WORKER_KEY", "dev-worker-key")      # shared secret for the simulator