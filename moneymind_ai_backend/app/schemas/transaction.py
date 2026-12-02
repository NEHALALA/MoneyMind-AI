
from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field, field_validator


class TransactionCreate(BaseModel):
    model_config = ConfigDict(
        populate_by_name=True,
        extra="forbid",
    )

    title: str = Field(min_length=1, max_length=120)
    category: str = Field(min_length=1, max_length=80)
    amount: float = Field(gt=0, allow_inf_nan=False)
    date: datetime = Field(default_factory=datetime.now)
    is_income: bool = Field(default=False, alias="isIncome")

    @field_validator("title", "category")
    @classmethod
    def validate_text(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("This field cannot be empty.")
        return value


class TransactionUpdate(BaseModel):
    model_config = ConfigDict(
        populate_by_name=True,
        extra="forbid",
    )

    title: str | None = Field(default=None, min_length=1, max_length=120)
    category: str | None = Field(default=None, min_length=1, max_length=80)
    amount: float | None = Field(default=None, gt=0, allow_inf_nan=False)
    date: datetime | None = None
    is_income: bool | None = Field(default=None, alias="isIncome")

    @field_validator("title", "category")
    @classmethod
    def validate_text(cls, value: str | None) -> str | None:
        if value is None:
            return value

        value = value.strip()
        if not value:
            raise ValueError("This field cannot be empty.")
        return value


class TransactionResponse(BaseModel):
    model_config = ConfigDict(
        from_attributes=True,
        populate_by_name=True,
    )

    id: str
    title: str
    category: str
    amount: float
    date: datetime
    is_income: bool = Field(alias="isIncome")
