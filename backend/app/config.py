from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    database_url: str = "postgresql+psycopg://drape:drape@localhost:5432/drape"
    upload_dir: str = "uploads"
    model_path: str = ""
    min_confidence: float = 0.60


settings = Settings()
