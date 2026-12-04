from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    database_url: str = "postgresql+psycopg://drape:drape@localhost:5432/drape"
    upload_dir: str = "uploads"
    # Path to the fine-tuned classifier (TorchScript). Empty = recognition stub.
    model_path: str = ""


settings = Settings()
