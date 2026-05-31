from pydantic import BaseModel, Field


class RegisterRequest(BaseModel):
    username: str = Field(min_length=3, max_length=64, description="用户名或手机号")
    password: str = Field(min_length=6, max_length=128)


class LoginRequest(BaseModel):
    username: str
    password: str


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    username: str


class UserResponse(BaseModel):
    username: str


class FavoriteRequest(BaseModel):
    icao: str = Field(min_length=4, max_length=4, description="ICAO 四字码")
    label: str = Field(default="", max_length=128, description="显示名称（可选）")


class FavoriteResponse(BaseModel):
    icao: str
    label: str = ""
