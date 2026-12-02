from typing import Protocol

from app.providers.discogs.models import (
    Artist,
    ArtistRequest,
    ReleaseRequest,
    ReleaseResponse,
    SearchRequest,
    SearchResponse,
)


class DiscogsCatalog(Protocol):
    async def search(self, request: SearchRequest) -> SearchResponse: ...
    async def get_release(self, request: ReleaseRequest) -> ReleaseResponse: ...
    async def get_artist(self, request: ArtistRequest) -> Artist: ...
