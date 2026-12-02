from typing import Annotated, Self

from pydantic import BaseModel, ConfigDict, Field, StringConstraints, model_validator
from pydantic.json_schema import JsonSchemaValue

from app.core.country import Country

NonEmptyStr = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1)]


def _require_response_arrays(schema: JsonSchemaValue) -> None:
    # List defaults are always serialized, even when omitted at construction.
    required = schema.setdefault("required", [])
    required.extend(
        name
        for name, field_schema in schema["properties"].items()
        if field_schema.get("type") == "array" and name not in required
    )


class AlbumSearchRequest(BaseModel):
    term: NonEmptyStr | None = None
    barcode: NonEmptyStr | None = None
    limit: int = Field(default=10, ge=1, le=100)

    @model_validator(mode="after")
    def require_search_value(self) -> Self:
        if self.term is None and self.barcode is None:
            raise ValueError("Provide term or barcode")
        return self


class AlbumSearchResult(BaseModel):
    model_config = ConfigDict(json_schema_extra=_require_response_arrays)

    id: int
    title: str
    artist: str
    thumbnail_url: str | None = None
    country: str | None = None
    country_info: Country | None = None
    year: int | None = None
    formats: list[str] = Field(default_factory=list)
    genres: list[str] = Field(default_factory=list)


class AlbumArtist(BaseModel):
    id: int | None = None
    name: str
    alt_name: str | None = None
    thumbnail_url: str | None = None


class AlbumDetailResponse(BaseModel):
    model_config = ConfigDict(json_schema_extra=_require_response_arrays)

    id: int
    title: str
    artists: list[AlbumArtist] = Field(default_factory=list)
    extra_artists: list[AlbumArtist] = Field(default_factory=list)
    discogs_url: str | None = None
    thumbnail_url: str | None = None
    cover_image_url: str | None = None
    year: int | None = None
    country: str | None = None
    country_info: Country | None = None
    formats: list[str] = Field(default_factory=list)
    labels: list[str] = Field(default_factory=list)
    genres: list[str] = Field(default_factory=list)
    barcodes: list[str] = Field(default_factory=list)


class AlbumTrack(BaseModel):
    id: int | None = None
    title: str
    position: str
    duration: int | None = None  # milliseconds
    preview_url: str | None = None


class AlbumTracksResponse(BaseModel):
    model_config = ConfigDict(json_schema_extra=_require_response_arrays)

    album_url: str | None = None
    tracks: list[AlbumTrack] = Field(default_factory=list)


class WikipediaExtract(BaseModel):
    title: str
    extract: str
    extract_markdown: str
    url: str


class WikipediaResponse(BaseModel):
    summary: WikipediaExtract | None
